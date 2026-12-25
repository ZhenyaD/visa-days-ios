import Foundation
import UserNotifications
import VisaDaysCore

/// Local notifications for the current stay.
@MainActor
final class Reminders {
    private let center = UNUserNotificationCenter.current()
    private let options: UNAuthorizationOptions = [.alert, .sound, .badge]
    private var isAllowed = false

    func readPermission() async {
        let settings = await center.notificationSettings()
        isAllowed = settings.authorizationStatus == .authorized
        if isAllowed, settings.badgeSetting == .notSupported {
            // Allowed before the app had a badge. This adds it without asking the user again.
            _ = try? await center.requestAuthorization(options: options)
        }
    }

    func requestPermission() async {
        isAllowed = (try? await center.requestAuthorization(options: options)) ?? false
    }

    /// Called when the user opens the app.
    func clearBadge() {
        center.setBadgeCount(0)
    }

    /// Replaces all scheduled notifications.
    /// - Returns: Delivery times to save, so that no reminder is sent twice.
    func schedule(_ due: [ReminderPlan.Reminder], for area: VisaArea?, planned: [String: Date]) -> [String: Date] {
        guard isAllowed else { return planned }
        let schedule = ReminderSchedule(due, planned: planned, now: .now)
        center.removeAllPendingNotificationRequests()
        guard let area else { return schedule.planned }
        for item in schedule.pending {
            let left = item.reminder.daysLeft
            let content = UNMutableNotificationContent()
            content.sound = .default
            content.badge = 1
            content.title = "\(left) days left in \(area.name)"
            content.body = "Must leave by \((item.reminder.day + left).fullText)"
            let seconds = max(1, item.date.timeIntervalSinceNow)
            let trigger: UNNotificationTrigger
            if seconds < 60 {
                trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
            } else {
                let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day, .hour, .minute], from: item.date)
                trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            }
            center.add(UNNotificationRequest(identifier: item.reminder.id, content: content, trigger: trigger))
        }
        return schedule.planned
    }
}
