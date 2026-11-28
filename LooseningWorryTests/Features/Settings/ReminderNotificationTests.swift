@testable import LooseningWorry
import Testing
import UserNotifications

@MainActor
struct ReminderNotificationTests {
    /// During the course the reminder is for the next lesson, which leads on to its task.
    @Test
    func `during the course the reminder names the next lesson`() throws {
        let lesson = try #require(LessonCatalog.bundled.lesson(day: 3))

        let request = ReminderNotification.request(at: .eightPM, next: lesson)

        #expect(request.content.title == "Day 3 is ready")
        #expect(request.content.body == "Worry as a behavior · 5 min")
        #expect(request.content.userInfo[ReminderNotification.lessonDayKey] as? Int == 3)
    }

    @Test
    func `after the course the reminder invites a check-in, every day at the chosen time`() throws {
        let request = ReminderNotification.request(at: ReminderTime(hour: 7, minute: 30), next: nil)

        #expect(request.content.title == "How are you right now?")
        #expect(request.content.body == "Take a few seconds to check in.")
        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.repeats)
        #expect(trigger.dateComponents.hour == 7)
        #expect(trigger.dateComponents.minute == 30)
        #expect(trigger.dateComponents.day == nil)
        #expect(request.content.userInfo[ReminderNotification.lessonDayKey] == nil)
    }

    /// Scheduling again under the same identifier replaces the reminder, so there's only ever one.
    @Test
    func `every reminder shares one identifier`() {
        let morning = ReminderNotification.request(at: ReminderTime(hour: 7, minute: 0), next: nil)
        let evening = ReminderNotification.request(at: .eightPM, next: nil)

        #expect(morning.identifier == evening.identifier)
        #expect(morning.identifier == ReminderNotification.identifier)
    }

    // MARK: - Check-backs

    static let calendar = ParkItViewModelTests.calendar

    private func worry(parkedOn parked: Int, due day: Int) -> ParkedWorry {
        let worry = ParkedWorry(text: "Never on the lock screen", checkBackAt: ParkItViewModelTests.day(day))
        worry.createdAt = ParkItViewModelTests.day(parked)
        return worry
    }

    /// Parked "In a week", it's due on the weekday it was parked; "on Wednesday" would read like today.
    @Test
    func `a worry parked a week or more before its day is named by its date`() {
        let request = ReminderNotification.request(
            at: .eightPM,
            next: nil,
            checkBacks: [worry(parkedOn: 18, due: 25)],
            calendar: Self.calendar,
        )

        #expect(request.content.title == "You parked a worry on 18 November")
    }

    /// The worry's own words never show on the lock screen; only the day it was parked.
    @Test
    func `a check-back due takes over the reminder, without the worry's words`() throws {
        let lesson = try #require(LessonCatalog.bundled.lesson(day: 3))

        let request = ReminderNotification.request(
            at: .eightPM,
            next: lesson,
            checkBacks: [worry(parkedOn: 25, due: 28)],
            calendar: Self.calendar,
        )

        #expect(request.content.title == "You parked a worry on Wednesday")
        #expect(request.content.body == "How did it turn out?")
        #expect(request.content.userInfo[ReminderNotification.checkBackKey] as? Bool == true)
        #expect(request.content.userInfo[ReminderNotification.lessonDayKey] == nil)
        #expect(request.identifier == ReminderNotification.identifier)
    }

    @Test
    func `several check-backs due share one reminder`() {
        let request = ReminderNotification.request(
            at: .eightPM,
            next: nil,
            checkBacks: [worry(parkedOn: 22, due: 25), worry(parkedOn: 23, due: 26)],
            calendar: Self.calendar,
        )

        #expect(request.content.title == "2 parked worries to check back on")
        #expect(request.content.body == "How did they turn out?")
    }

    /// From Wednesday 9:40 pm the next 8 pm reminder is Thursday's. A worry is asked about on its day and the day
    /// after.
    @Test
    func `the next reminder asks about worries due that day or the day before`() {
        let thursday = worry(parkedOn: 20, due: 26)
        let wednesday = worry(parkedOn: 20, due: 25)
        let tuesday = worry(parkedOn: 20, due: 24)
        let friday = worry(parkedOn: 20, due: 27)
        let answered = worry(parkedOn: 20, due: 26)
        answered.answer(.turnedOutFine, at: ParkItViewModelTests.now)

        let due = ReminderNotification.checkBacks(
            in: [thursday, wednesday, tuesday, friday, answered],
            forReminderAt: .eightPM,
            now: ParkItViewModelTests.now,
            calendar: Self.calendar,
        )

        #expect(due.map(\.checkBackAt) == [wednesday.checkBackAt, thursday.checkBackAt])
    }
}
