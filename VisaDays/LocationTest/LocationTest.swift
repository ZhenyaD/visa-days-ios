import CoreLocation
import UIKit

/// Temporary. Shows how often iOS reports the country while the app is closed.
/// Remove this folder once the real location code exists.
@MainActor
final class LocationTest: NSObject, ObservableObject {
    static let shared = LocationTest()

    struct Check: Codable, Identifiable {
        var id = UUID()
        let date: Date
        /// Nil when the country could not be looked up, for example with no internet.
        let countryCode: String?
        let inBackground: Bool
    }

    @Published private(set) var checks: [Check] = []
    @Published private(set) var status: CLAuthorizationStatus = .notDetermined

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private let storageKey = "locationTestChecks"
    private let maxChecks = 500

    private override init() {
        super.init()
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode([Check].self, from: data) {
            checks = saved
        }
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.delegate = self
        status = manager.authorizationStatus
    }

    /// Low-power monitoring. With "Always" access, iOS can wake the app for it.
    func start() {
        guard status == .authorizedAlways || status == .authorizedWhenInUse else { return }
        manager.startMonitoringSignificantLocationChanges()
        manager.startMonitoringVisits()
    }

    func checkNow() {
        guard status == .authorizedAlways || status == .authorizedWhenInUse else { return }
        manager.requestLocation()
    }

    /// iOS asks in two steps: first "While Using the App", then "Always".
    func requestAccess() {
        if status == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if status == .authorizedWhenInUse {
            manager.requestAlwaysAuthorization()
        }
    }

    func clear() {
        checks = []
        save()
    }

    private func record(_ location: CLLocation) {
        let inBackground = UIApplication.shared.applicationState == .background
        // Keeps the app awake long enough to look up the country.
        let task = UIApplication.shared.beginBackgroundTask(withName: "Country lookup")
        Task {
            let placemarks = try? await geocoder.reverseGeocodeLocation(location)
            add(Check(
                date: Date(),
                countryCode: placemarks?.first?.isoCountryCode,
                inBackground: inBackground
            ))
            UIApplication.shared.endBackgroundTask(task)
        }
    }

    private func add(_ check: Check) {
        // One move can be reported more than once within seconds.
        if let last = checks.first,
           last.countryCode == check.countryCode,
           last.inBackground == check.inBackground,
           check.date.timeIntervalSince(last.date) < 60 {
            return
        }
        checks.insert(check, at: 0)
        checks = Array(checks.prefix(maxChecks))
        save()
    }

    private func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(checks), forKey: storageKey)
    }
}

// The manager is created on the main thread, so it calls its delegate there.
extension LocationTest: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let newStatus = manager.authorizationStatus
        MainActor.assumeIsolated {
            status = newStatus
            start()
            checkNow()
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        MainActor.assumeIsolated { record(location) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didVisit visit: CLVisit) {
        let location = CLLocation(latitude: visit.coordinate.latitude, longitude: visit.coordinate.longitude)
        MainActor.assumeIsolated { record(location) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // A failed check leaves a gap in the list, which is what the test measures.
    }
}
