import Foundation
@testable import LooseningWorry
import Testing

/// What the Parked worries screen, the Home card and Insights show from every parked worry.
@MainActor
struct ParkedWorriesTests {
    static let calendar = ParkItViewModelTests.calendar
    /// Wednesday 25 November 2026, 9:40 pm.
    static let now = ParkItViewModelTests.now

    private func worry(_ text: String, due day: Int, step: String? = nil) -> ParkedWorry {
        let worry = ParkedWorry(text: text, checkBackAt: ParkItViewModelTests.day(day))
        worry.stepText = step
        return worry
    }

    private func answered(_ outcome: ParkOutcome, on day: Int) -> ParkedWorry {
        let worry = worry("Answered on \(day)", due: day)
        worry.answer(outcome, at: ParkItViewModelTests.day(day))
        return worry
    }

    @Test
    func `the numbers wait for three answers`() {
        let two = ParkedWorries([answered(.turnedOutFine, on: 1), answered(.hardButCoped, on: 2)])
        #expect(two.summary == nil)

        let worries = ParkedWorries([
            answered(.turnedOutFine, on: 1), answered(.turnedOutFine, on: 2), answered(.hardButCoped, on: 3),
            answered(.asBadAsFeared, on: 4), worry("Waiting", due: 30),
        ])
        #expect(worries.summary == ParkedWorries.Summary(fine: 2, coped: 1, asBadAsFeared: 1))
        #expect(worries.summary?.total == 4)
    }

    @Test
    func `waiting lists the unanswered, soonest check-back first, steps included`() {
        let later = worry("Later", due: 28)
        let sooner = worry("Sooner", due: 26, step: "Ask Sam")
        let worries = ParkedWorries([later, answered(.turnedOutFine, on: 3), sooner])

        #expect(worries.waiting.map(\.text) == ["Sooner", "Later"])
    }

    @Test
    func `turned out lists the answered, newest first`() {
        let worries = ParkedWorries([
            answered(.turnedOutFine, on: 3), answered(.hardButCoped, on: 9), answered(.asBadAsFeared, on: 5),
        ])

        #expect(worries.turnedOut.map(\.text) == ["Answered on 9", "Answered on 5", "Answered on 3"])
    }

    @Test
    func `next steps list every step, newest first, and count the open ones`() {
        let first = worry("First", due: 26, step: "Run through the slides")
        first.createdAt = ParkItViewModelTests.day(20)
        let second = worry("Second", due: 27, step: "Ask Sam")
        second.createdAt = ParkItViewModelTests.day(22)
        second.stepDoneAt = ParkItViewModelTests.day(23)
        let worries = ParkedWorries([first, second, worry("Parked", due: 26)])

        #expect(worries.nextSteps.map(\.text) == ["Second", "First"])
        #expect(worries.openSteps == 1)
    }

    /// A check-back is due from the start of its day.
    @Test
    func `the worries due are the waiting ones whose day has come`() {
        let today = worry("Today", due: 25)
        let past = worry("Past", due: 21)
        let tomorrow = worry("Tomorrow", due: 26)
        let worries = ParkedWorries([today, past, tomorrow, answered(.turnedOutFine, on: 20)])

        #expect(worries.due(now: Self.now).map(\.text) == ["Past", "Today"])
    }

    @Test
    func `home shows a due check-back first, then open steps, else nothing`() {
        let due = worry("Due", due: 25)
        let step = worry("Step", due: 28, step: "Ask Sam")

        #expect(ParkedWorries([due, step]).homeCard(now: Self.now) == .checkBack(count: 1))
        #expect(ParkedWorries([step]).homeCard(now: Self.now) == .nextSteps(count: 1))
        #expect(ParkedWorries([worry("Later", due: 28)]).homeCard(now: Self.now) == nil)
    }

    // MARK: - What the reminder asks about

    @Test
    func `the reminder key changes when a worry is parked`() {
        let first = worry("First", due: 26)

        #expect(ParkedWorries([first]).reminderKey != ParkedWorries([first, worry("Second", due: 28)]).reminderKey)
    }

    @Test
    func `the reminder key changes when a waiting worry is answered`() {
        let first = worry("First", due: 26)
        let second = worry("Second", due: 26)
        let before = ParkedWorries([first, second]).reminderKey

        first.answer(.turnedOutFine, at: Self.now)
        let third = worry("Third", due: 26)

        // Still two waiting for the same day, but not the same two.
        #expect(ParkedWorries([first, second, third]).reminderKey != before)
    }

    @Test
    func `the reminder key changes when too soon to tell moves the day`() {
        let parked = worry("Parked", due: 25)
        let before = ParkedWorries([parked]).reminderKey

        let checkBack = CheckBackViewModel(due: [parked], all: [parked])
        checkBack.pick(.tooSoon)
        checkBack.again = .inAWeek
        checkBack.finish(now: Self.now, calendar: Self.calendar) {}

        #expect(ParkedWorries([parked]).reminderKey != before)
    }

    @Test
    func `the reminder key changes when a worry is deleted`() {
        let kept = worry("Kept", due: 26)
        let deleted = worry("Deleted", due: 26)

        #expect(ParkedWorries([kept]).reminderKey != ParkedWorries([kept, deleted]).reminderKey)
    }

    @Test
    func `ticking a step leaves the reminder key alone`() {
        let stepped = worry("Stepped", due: 28, step: "Ask Sam")
        let before = ParkedWorries([stepped]).reminderKey

        stepped.stepDoneAt = Self.now
        #expect(ParkedWorries([stepped]).reminderKey == before)

        stepped.stepDoneAt = nil
        #expect(ParkedWorries([stepped]).reminderKey == before)
    }

    @Test
    func `the reminder key doesn't depend on the order the worries come in`() {
        let first = worry("First", due: 26)
        let second = worry("Second", due: 26)
        let later = worry("Later", due: 28)

        #expect(
            ParkedWorries([first, second, later]).reminderKey == ParkedWorries([later, second, first]).reminderKey
        )
    }

    // MARK: - Waiting rows

    private func line(dueOn day: Int) -> String {
        String(localized: ParkedWorries.checkBackLine(
            for: worry("Waiting", due: day),
            now: Self.now,
            calendar: Self.calendar,
        ))
    }

    @Test
    func `a waiting row says when it'll be checked back, as the done screen does`() {
        #expect(line(dueOn: 25) == "How did it turn out?")
        #expect(line(dueOn: 26) == "Check back tomorrow")
        #expect(line(dueOn: 28) == "Check back Saturday")
        // 2 December.
        #expect(line(dueOn: 32) == "Check back next Wednesday")
    }
}
