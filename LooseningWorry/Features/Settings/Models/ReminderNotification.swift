import Foundation
import UserNotifications

/// The daily reminder as the system shows it. By priority: a parked worry due, the next lesson during the course, an
/// invitation to check in after it. It stays one repeating notification; its message is chosen again each time it's
/// scheduled, which the app does on every foreground.
enum ReminderNotification {
    /// One identifier for every reminder, so scheduling again replaces it and tapping it can be recognized.
    static let identifier = "reminder.daily"
    /// The day of the lesson a reminder names, so tapping it opens that lesson.
    static let lessonDayKey = "lessonDay"
    /// Set when the reminder asks about parked worries, so tapping it opens the check-back.
    static let checkBackKey = "checkBack"

    /// `next` is the lesson to name, or `nil` once the course is done. `checkBacks` are the parked worries due by this
    /// reminder; any at all take it over. The text is fixed when it's scheduled, so `CourseReminder` schedules it
    /// again on each foreground.
    static func request(
        at time: ReminderTime,
        next: Lesson?,
        checkBacks: [ParkedWorry] = [],
        calendar: Calendar = .current,
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        if !checkBacks.isEmpty {
            fillCheckBack(content, for: checkBacks, calendar: calendar)
        } else if let next {
            content.title = String(localized: "reminder.lesson.title", defaultValue: "Day \(next.day) is ready")
            content.body = String(
                localized: "reminder.lesson.body",
                defaultValue: "\(next.title) · \(next.minutes) min",
            )
            content.userInfo = [lessonDayKey: next.day]
        } else {
            content.title = String(localized: "reminder.checkIn.title", defaultValue: "How are you right now?")
            content.body = String(localized: "reminder.checkIn.body", defaultValue: "Take a few seconds to check in.")
        }
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: DateComponents(hour: time.hour, minute: time.minute),
            repeats: true,
        )
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }

    /// Asks about parked worries, by the day it was parked: the worry's own words never show on the lock screen. It
    /// shows on the check-back day or the day after, so a worry parked a week or more before that is named by its date:
    /// its weekday could be today's.
    static func fillCheckBack(_ content: UNMutableNotificationContent, for worries: [ParkedWorry], calendar: Calendar) {
        if worries.count == 1, let worry = worries.first {
            let isWeekOld = ParkDay.days(from: worry.createdAt, to: worry.checkBackAt, calendar: calendar) >= 6
            let day = isWeekOld
                ? ParkDay.date(worry.createdAt, calendar: calendar)
                : ParkDay.weekday(worry.createdAt, calendar: calendar)
            content.title = String(localized: "reminder.checkBack.title", defaultValue: "You parked a worry on \(day)")
            content.body = String(localized: "reminder.checkBack.body", defaultValue: "How did it turn out?")
        } else {
            let count = worries.count
            content.title = String(
                localized: "reminder.checkBacks.title",
                defaultValue: "\(count) parked worries to check back on",
            )
            content.body = String(localized: "reminder.checkBacks.body", defaultValue: "How did they turn out?")
        }
        content.userInfo = [checkBackKey: true]
    }

    /// The waiting worries the next reminder after `now` asks about: those due on its day or the day before. Oldest
    /// check-back first. The reminder repeats with whatever it was last given, so an unanswered worry gives the lessons
    /// back only once the app has been opened again after its second day.
    static func checkBacks(
        in worries: [ParkedWorry],
        forReminderAt time: ReminderTime,
        now: Date,
        calendar: Calendar,
    ) -> [ParkedWorry] {
        let todays = time.date(on: now, calendar: calendar)
        let reminder = todays > now ? todays : calendar.date(byAdding: .day, value: 1, to: todays) ?? todays
        let reminderDay = calendar.startOfDay(for: reminder)
        let dayBefore = calendar.date(byAdding: .day, value: -1, to: reminderDay) ?? reminderDay
        return ParkedWorries(worries).waiting.filter { worry in
            let due = calendar.startOfDay(for: worry.checkBackAt)
            return due >= dayBefore && due <= reminderDay
        }
    }
}
