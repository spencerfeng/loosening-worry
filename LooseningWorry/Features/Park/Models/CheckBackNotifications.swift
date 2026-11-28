import Foundation
import UserNotifications

/// With the daily reminder off, check-backs get notifications of their own: one at 6 pm on each day a worry is due,
/// several sharing it, so there's never more than one a day. Rebuilt on every foreground, so worries parked or answered
/// on another device are picked up, and a day whose 6 pm has passed is never scheduled again: each is sent once.
enum CheckBackNotifications {
    /// Every check-back notification's identifier starts with this, so they can all be replaced together.
    static let identifierPrefix = "checkBack."
    static let hour = 18

    static func requests(for worries: [ParkedWorry], now: Date, calendar: Calendar) -> [UNNotificationRequest] {
        let byDay = Dictionary(grouping: ParkedWorries(worries).waiting) { calendar.startOfDay(for: $0.checkBackAt) }
        return byDay.keys.sorted().compactMap { day in
            guard
                let fireAt = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day),
                fireAt > now,
                let worries = byDay[day]
            else { return nil }
            let content = UNMutableNotificationContent()
            ReminderNotification.fillCheckBack(content, for: worries, calendar: calendar)
            content.sound = .default
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireAt)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            // The local day, as the trigger has it: ISO 8601 formatting would give the GMT one.
            let id = identifierPrefix + String(
                format: "%04d-%02d-%02d",
                parts.year ?? 0,
                parts.month ?? 0,
                parts.day ?? 0,
            )
            return UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        }
    }
}
