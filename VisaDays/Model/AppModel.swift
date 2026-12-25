import Foundation
import Observation
import VisaDaysCore

/// The state behind all screens.
@MainActor
@Observable
final class AppModel {
    static let shared = AppModel()

    enum LocationAccess {
        case notAsked, off, on
    }

    struct Notice: Identifiable {
        let id = UUID()
        let text: String
        fileprivate let undo: Snapshot
    }

    fileprivate struct Snapshot {
        let tracked: [String]
        let past: [Trip]
        let trips: [Trip]
    }

    private(set) var data = AppData()
    private(set) var list: AreaList
    private(set) var today = Day(.now)
    private(set) var locationAccess = LocationAccess.notAsked
    /// A short message with an Undo button.
    private(set) var notice: Notice?

    @ObservationIgnored private let file = AppDataFile()
    @ObservationIgnored private let listSource = AreaListSource()
    /// False while the saved file cannot be opened. Saving then would erase it.
    @ObservationIgnored private var isLoaded = false
    @ObservationIgnored private lazy var tracker = LocationTracker(model: self)
    @ObservationIgnored private let reminders = Reminders()

    private init() {
        list = listSource.load()
        loadIfNeeded()
    }

    var ledger: Ledger {
        Ledger(today: today, list: list, past: data.past, trips: data.trips, presence: data.presence)
    }

    // MARK: Life cycle

    func start() {
        tracker.start()
        Task {
            await reminders.readPermission()
            refresh()
        }
    }

    func becameActive() {
        refresh()
        reminders.clearBadge()
        tracker.checkNow()
        Task {
            await reminders.readPermission()
            refresh()
            if let newer = await listSource.update(from: list) {
                list = newer
                refresh()
            }
        }
    }

    func refresh() {
        loadIfNeeded()
        let now = Day(.now)
        if today != now { today = now }
        updateReminders()
    }

    private func loadIfNeeded() {
        guard !isLoaded, let saved = try? file.load() else { return }
        data = saved
        isLoaded = true
    }

    private func change(_ edit: (inout AppData) -> Void) {
        edit(&data)
        updateReminders()
        save()
    }

    private func save() {
        guard isLoaded else { return }
        try? file.save(data)
    }

    // MARK: Countries

    func isTracked(_ id: String) -> Bool {
        data.tracked.contains(id)
    }

    func track(_ id: String) {
        guard !isTracked(id) else { return }
        change { $0.tracked.append(id) }
    }

    func toggleTracking(_ id: String) {
        if isTracked(id) {
            change { $0.tracked.removeAll { $0 == id } }
        } else {
            track(id)
        }
    }

    func untrack(_ area: VisaArea) {
        offerUndo("\(area.name) removed")
        change { $0.tracked.removeAll { $0 == area.id } }
    }

    // MARK: Trips

    func savePast(_ trip: Trip) {
        change { data in
            data.past.removeAll { $0.id == trip.id }
            data.past.append(trip)
        }
    }

    func saveFuture(_ trip: Trip, shifting shift: ShiftPlan?) {
        if let shift {
            let count = shift.tripIDs.count
            offerUndo("\(count) later \(count == 1 ? "trip" : "trips") moved by \(shift.days.dayText)")
        }
        change { data in
            if let shift { data.trips = shift.applied(to: data.trips) }
            data.trips.removeAll { $0.id == trip.id }
            data.trips.append(trip)
        }
    }

    func deletePast(_ id: UUID) {
        offerUndo("Past trip removed")
        change { $0.past.removeAll { $0.id == id } }
    }

    func deleteFuture(_ id: UUID) {
        offerUndo("Trip removed")
        change { $0.trips.removeAll { $0.id == id } }
    }

    // MARK: Undo

    private func offerUndo(_ text: String) {
        notice = Notice(text: text, undo: Snapshot(tracked: data.tracked, past: data.past, trips: data.trips))
    }

    func undo() {
        guard let old = notice?.undo else { return }
        notice = nil
        change { data in
            data.tracked = old.tracked
            data.past = old.past
            data.trips = old.trips
        }
    }

    func dismissNotice() {
        notice = nil
    }

    // MARK: Location

    func requestLocation() {
        tracker.requestAccess()
    }

    func locationAccessChanged(to access: LocationAccess) {
        locationAccess = access
        updateReminders()
        save()
    }

    /// Queues a location until its country is known. Older and repeated reports are ignored.
    func add(_ fix: LocationFix) {
        loadIfNeeded()
        let latest = data.pendingFixes.last?.date ?? data.lastFixDate ?? .distantPast
        guard isLoaded, fix.date > latest else { return }
        data.pendingFixes.append(fix)
        save()
    }

    /// Counts the first queued location. `countryCode` is nil at sea.
    func resolveFirstFix(countryCode: String?, timeZone: TimeZone?) {
        guard let fix = data.pendingFixes.first else { return }
        let day = Day(fix.date, in: timeZone ?? .current)
        change { data in
            data.pendingFixes.removeFirst()
            data.lastFixDate = fix.date
            guard let countryCode else { return }
            let result = Presence.recording(countryCode: countryCode, on: day, after: data.presence, in: list)
            data.presence = result.presence
            if let finished = result.finished {
                data.past.append(finished)
                // Undo would also remove the stay that was just added.
                notice = nil
            }
        }
    }

    // MARK: Notifications

    /// Asked once the user tracks something, because notifications are only about tracked areas.
    func requestNotificationsIfUseful() {
        guard !data.tracked.isEmpty else { return }
        Task {
            await reminders.requestPermission()
            refresh()
            save()
        }
    }

    private func updateReminders() {
        let ledger = ledger
        var due: [ReminderPlan.Reminder] = []
        var area: VisaArea?
        if locationAccess == .on, let current = ledger.currentArea, isTracked(current.id), let stay = ledger.currentStay {
            area = current
            due = ReminderPlan(area: current, stay: stay, today: today).reminders
        }
        let planned = reminders.schedule(due, for: area, planned: data.plannedReminders)
        if planned != data.plannedReminders {
            data.plannedReminders = planned
            save()
        }
    }
}
