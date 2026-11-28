import Foundation
@testable import LooseningWorry
import Testing
import UserNotifications

/// With the daily reminder off, a check-back gets a notification of its own: one at 6 pm on each day a worry is due.
@MainActor
struct CheckBackNotificationsTests {
    static let calendar = ParkItViewModelTests.calendar

    private func worry(parkedOn parked: Int, due day: Int) -> ParkedWorry {
        let worry = ParkedWorry(text: "Never on the lock screen", checkBackAt: ParkItViewModelTests.day(day))
        worry.createdAt = ParkItViewModelTests.day(parked)
        return worry
    }

    @Test
    func `each day a worry is due gets one notification at 6 pm, several sharing it`() throws {
        let worries = [worry(parkedOn: 20, due: 27), worry(parkedOn: 21, due: 27), worry(parkedOn: 23, due: 28)]

        let requests = CheckBackNotifications.requests(
            for: worries,
            now: ParkItViewModelTests.now,
            calendar: Self.calendar,
        )

        #expect(requests.count == 2)
        let first = try #require(requests.first)
        #expect(first.content.title == "2 parked worries to check back on")
        #expect(first.content.userInfo[ReminderNotification.checkBackKey] as? Bool == true)
        let trigger = try #require(first.trigger as? UNCalendarNotificationTrigger)
        #expect(!trigger.repeats)
        #expect(trigger.dateComponents.year == 2026)
        #expect(trigger.dateComponents.month == 11)
        #expect(trigger.dateComponents.day == 27)
        #expect(trigger.dateComponents.hour == 18)
        // Named by the local day, not the GMT one: midnight in Sydney is still the day before in GMT.
        #expect(first.identifier == "checkBack.2026-11-27")
        #expect(requests.last?.content.title == "You parked a worry on Monday")
        #expect(Set(requests.map(\.identifier)).count == 2)
        #expect(requests.allSatisfy { $0.identifier.hasPrefix(CheckBackNotifications.identifierPrefix) })
    }

    /// It's 9:40 pm: today's 6 pm has passed, and a notification is sent once only.
    @Test
    func `a day whose 6 pm has passed gets none, and answered worries none`() {
        let answered = worry(parkedOn: 20, due: 27)
        answered.answer(.turnedOutFine, at: ParkItViewModelTests.now)

        let requests = CheckBackNotifications.requests(
            for: [worry(parkedOn: 20, due: 25), worry(parkedOn: 20, due: 21), answered],
            now: ParkItViewModelTests.now,
            calendar: Self.calendar,
        )

        #expect(requests.isEmpty)
    }
}
