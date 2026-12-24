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
