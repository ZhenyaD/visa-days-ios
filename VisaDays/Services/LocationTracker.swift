import CoreLocation
import UIKit

/// Finds out which country the phone is in, also while the app is closed.
///
/// iOS does not run apps at a fixed time each day. It wakes this one after a move of
/// about 500 metres or more, which is enough to notice a new country.
@MainActor
final class LocationTracker: NSObject {
    private unowned let model: AppModel
    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var isResolving = false
    private var userAskedForAccess = false
    private var lastResolved: CLLocation?

    init(model: AppModel) {
        self.model = model
        super.init()
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.delegate = self
    }

    private var isAllowed: Bool {
        manager.authorizationStatus == .authorizedAlways || manager.authorizationStatus == .authorizedWhenInUse
    }

    func start() {
        reportAccess()
        guard isAllowed else { return }
        manager.startMonitoringSignificantLocationChanges()
        manager.startMonitoringVisits()
        resolve()
    }

    func checkNow() {
        resolve()
        if isAllowed { manager.requestLocation() }
    }

    /// iOS asks in two steps: first "While Using the App", then "Always".
    func requestAccess() {
        userAskedForAccess = true
        manager.requestWhenInUseAuthorization()
    }

    private func reportAccess() {
        switch manager.authorizationStatus {
        case .notDetermined: model.locationAccessChanged(to: .notAsked)
        case .authorizedAlways, .authorizedWhenInUse: model.locationAccessChanged(to: .on)
        default: model.locationAccessChanged(to: .off)
        }
    }

    private func accessChanged() {
        if userAskedForAccess, manager.authorizationStatus == .authorizedWhenInUse {
            userAskedForAccess = false
            manager.requestAlwaysAuthorization()
        }
        start()
        checkNow()
    }

    private func add(_ location: CLLocation, date: Date) {
        guard location.horizontalAccuracy >= 0, location.horizontalAccuracy < 50_000 else { return }
        // Apple limits how often a country can be looked up, so small moves on one day are skipped.
        if let last = lastResolved, location.distance(from: last) < 2_000,
           Calendar.current.isDate(date, inSameDayAs: last.timestamp) { return }
        model.add(LocationFix(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, date: date))
        resolve()
    }

    /// Looks up the country of every queued location, oldest first.
    private func resolve() {
        guard !isResolving, !model.data.pendingFixes.isEmpty else { return }
        isResolving = true
        // Keeps the app awake long enough to finish.
        var task = UIBackgroundTaskIdentifier.invalid
        task = UIApplication.shared.beginBackgroundTask(withName: "Country lookup") {
            UIApplication.shared.endBackgroundTask(task)
            task = .invalid
        }
        Task {
            while let fix = model.data.pendingFixes.first {
                let location = CLLocation(
                    coordinate: CLLocationCoordinate2D(latitude: fix.latitude, longitude: fix.longitude),
                    altitude: 0, horizontalAccuracy: 0, verticalAccuracy: 0, timestamp: fix.date
                )
                do {
                    let place = try await geocoder.reverseGeocodeLocation(location).first
                    model.resolveFirstFix(countryCode: place?.isoCountryCode, timeZone: place?.timeZone)
                    lastResolved = location
                } catch let error as CLError where error.code == .geocodeFoundNoResult || error.code == .geocodeFoundPartialResult {
                    model.resolveFirstFix(countryCode: nil, timeZone: nil)
                } catch {
                    // No internet. The location stays in the queue for the next check.
                    break
                }
            }
            isResolving = false
            if task != .invalid {
                UIApplication.shared.endBackgroundTask(task)
                task = .invalid
            }
        }
    }
}

// The manager is created on the main thread, so it calls its delegate there.
extension LocationTracker: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        MainActor.assumeIsolated { accessChanged() }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        MainActor.assumeIsolated { add(location, date: location.timestamp) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didVisit visit: CLVisit) {
        // A visit can be reported long after it ended, so its own dates are used, not the current time.
        let date = visit.departureDate != .distantFuture ? visit.departureDate : visit.arrivalDate
        guard date != .distantPast else { return }
        let location = CLLocation(
            coordinate: visit.coordinate, altitude: 0, horizontalAccuracy: visit.horizontalAccuracy,
            verticalAccuracy: 0, timestamp: date
        )
        MainActor.assumeIsolated { add(location, date: date) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Nothing is recorded. The missed days rule covers the gap.
    }
}
