import Foundation
import os

/// Keeps the daily reminder's message current: schedules it again, at the person's time, on every foreground, so it
/// asks
/// about a parked worry due or names the next lesson as it stands, here or synced from another device. A reminder
/// that's off stays off, and parked worries then get their own 6 pm notifications where notifications are allowed.
@MainActor
struct CourseReminder {
    let settings: ReminderSettings
    let scheduler: any ReminderScheduler

    func refresh() async {
        guard settings.isOn else {
            // Asking is left to the first worry parked; nothing is asked here.
            if await scheduler.permissionStatus() == .allowed {
                await scheduler.scheduleCheckBacks()
            }
            return
        }
        await scheduler.cancelCheckBacks()
        do {
            try await scheduler.scheduleDaily(at: settings.time)
        } catch {
            // The reminder already scheduled stays, naming an earlier lesson; the next refresh tries again.
            Self.logger.error("Couldn't schedule the reminder again: \(error)")
        }
    }

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "LooseningWorry",
        category: "Reminder",
    )
}
