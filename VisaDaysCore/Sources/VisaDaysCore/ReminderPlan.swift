import Foundation

/// The notifications for the current stay: 14, 7 and 0 days left.
public struct ReminderPlan: Equatable, Sendable {
    public struct Reminder: Equatable, Identifiable, Sendable {
        public let id: String
        public let daysLeft: Int
        public let day: Day
    }

    public static let thresholds = [14, 7, 0]
    /// Local time of day, so that a reminder never arrives at night.
    public static let hour = 10

    public let reminders: [Reminder]

    /// Reminders for today and later. A day that has passed gets none.
    public init(area: VisaArea, stay: CurrentStay, today: Day) {
        reminders = Self.thresholds.compactMap { daysLeft in
            let day = stay.leaveBy - daysLeft
            // A stay shorter than the threshold starts below it and never reaches it.
            guard day >= today, day >= stay.start else { return nil }
            return Reminder(id: "\(area.id)-\(daysLeft)-\(day.iso)", daysLeft: daysLeft, day: day)
        }
    }
}

/// Decides when each reminder is delivered, so that none is sent twice when days are recalculated.
public struct ReminderSchedule: Equatable, Sendable {
    public struct Item: Equatable, Sendable {
        public let reminder: ReminderPlan.Reminder
        public let date: Date
    }

    /// Delivery times by reminder id. Save it and pass it back in next time.
    public let planned: [String: Date]
    /// Reminders that still have to be delivered.
    public let pending: [Item]

    public init(_ reminders: [ReminderPlan.Reminder], planned previous: [String: Date], now: Date, timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        // Delivered reminders are remembered for a week. Undelivered ones that no longer apply are dropped.
        var planned = previous.filter { $0.value <= now && now.timeIntervalSince($0.value) < 7 * 86_400 }
        var pending: [Item] = []
        for reminder in reminders where planned[reminder.id] == nil {
            let c = reminder.day.components
            let parts = DateComponents(year: c.year, month: c.month, day: c.day, hour: ReminderPlan.hour)
            guard let morning = calendar.date(from: parts) else { continue }
            // After the usual hour, for example on arrival in the afternoon, the reminder is sent at once.
            let date = morning > now ? morning : previous[reminder.id] ?? now.addingTimeInterval(5)
            planned[reminder.id] = date
            pending.append(Item(reminder: reminder, date: date))
        }
        self.planned = planned
        self.pending = pending
    }
}
