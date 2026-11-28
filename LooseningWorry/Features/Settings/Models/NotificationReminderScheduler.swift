import os
import UserNotifications

/// Schedules the daily reminder with the system's notification center.
struct NotificationReminderScheduler: ReminderScheduler {
    /// The lesson the reminder names, looked up each time it's scheduled; `nil` once the course is done. It reads the
    /// app's main database context, so it runs on the main actor.
    let nextLesson: @MainActor () -> Lesson?
    /// Every parked worry, for the check-backs the reminder asks about or that get notifications of their own.
    let parkedWorries: @MainActor () -> [ParkedWorry]

    init(
        nextLesson: @escaping @MainActor () -> Lesson?,
        parkedWorries: @escaping @MainActor () -> [ParkedWorry] = { [] },
    ) {
        self.nextLesson = nextLesson
        self.parkedWorries = parkedWorries
    }

    private var center: UNUserNotificationCenter {
        .current()
    }

    func permissionStatus() async -> ReminderPermission {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: .notAsked
        case .denied: .denied
        // Provisional and ephemeral delivery still deliver the reminder.
        case .authorized, .provisional, .ephemeral: .allowed
        @unknown default: .denied
        }
    }

    /// A request that fails to reach the person counts as a refusal: the screen then says how to allow
    /// notifications in iOS Settings.
    func askPermission() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            Self.logger.error("Couldn't ask for notification permission: \(error)")
            return false
        }
    }

    func scheduleDaily(at time: ReminderTime) async throws {
        let lesson = nextLesson()
        let checkBacks = ReminderNotification.checkBacks(
            in: parkedWorries(),
            forReminderAt: time,
            now: .now,
            calendar: .current,
        )
        try await center.add(ReminderNotification.request(at: time, next: lesson, checkBacks: checkBacks))
    }

    func scheduleCheckBacks() async {
        await cancelCheckBacks()
        for request in CheckBackNotifications.requests(for: parkedWorries(), now: .now, calendar: .current) {
            do {
                try await center.add(request)
            } catch {
                Self.logger.error("Couldn't schedule a check-back: \(error)")
            }
        }
    }

    func cancelCheckBacks() async {
        let ids = await center.pendingNotificationRequests().map(\.identifier)
            .filter { $0.hasPrefix(CheckBackNotifications.identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    func cancel() {
        center.removePendingNotificationRequests(withIdentifiers: [ReminderNotification.identifier])
    }

    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "LooseningWorry",
        category: "Reminder",
    )
}
