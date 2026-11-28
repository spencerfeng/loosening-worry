import Foundation
@testable import LooseningWorry
import Testing

/// The reminder names the next lesson, so it's scheduled again whenever that changes.
@MainActor
final class CourseReminderTests {
    private let suiteName = "CourseReminderTests.\(UUID().uuidString)"
    private let defaults: UserDefaults
    private let scheduler = FakeReminderScheduler()

    init() throws {
        defaults = try #require(UserDefaults(suiteName: suiteName))
    }

    isolated deinit {
        defaults.removePersistentDomain(forName: suiteName)
    }

    private var settings: ReminderSettings {
        ReminderSettings(defaults: defaults)
    }

    @Test
    func `a reminder that's on is scheduled again at its time`() async {
        settings.isOn = true
        settings.time = ReminderTime(hour: 7, minute: 30)

        await CourseReminder(settings: settings, scheduler: scheduler).refresh()

        #expect(scheduler.scheduled == ReminderTime(hour: 7, minute: 30))
    }

    /// A check-back takes over the daily reminder instead, so none of its own may arrive too.
    @Test
    func `while the reminder is on, check-backs get no notifications of their own`() async {
        settings.isOn = true
        scheduler.permission = .allowed

        await CourseReminder(settings: settings, scheduler: scheduler).refresh()

        #expect(scheduler.checkBacks == .cleared)
    }

    @Test
    func `with the reminder off, check-backs get their own notifications where allowed`() async {
        scheduler.permission = .allowed

        await CourseReminder(settings: settings, scheduler: scheduler).refresh()

        #expect(scheduler.checkBacks == .scheduled)
        #expect(scheduler.scheduled == nil)
    }

    /// Never asks: that's for the first worry parked.
    @Test(arguments: [ReminderPermission.notAsked, .denied])
    func `with the reminder off and notifications not allowed, nothing is scheduled or asked`(
        permission: ReminderPermission
    ) async {
        scheduler.permission = permission

        await CourseReminder(settings: settings, scheduler: scheduler).refresh()

        #expect(scheduler.checkBacks == nil)
        #expect(scheduler.askCount == 0)
    }

    @Test
    func `a reminder that's off stays off`() async {
        await CourseReminder(settings: settings, scheduler: scheduler).refresh()

        #expect(scheduler.scheduled == nil)
    }
}
