import Foundation
@testable import LooseningWorry
import Testing

/// "How did it turn out?": the worries due, oldest first, one at a time.
@MainActor
struct CheckBackViewModelTests {
    static let calendar = ParkItViewModelTests.calendar
    static let now = ParkItViewModelTests.now

    private func worry(_ text: String, due day: Int) -> ParkedWorry {
        ParkedWorry(text: text, checkBackAt: ParkItViewModelTests.day(day))
    }

    private func answered(_ outcome: ParkOutcome) -> ParkedWorry {
        let worry = worry("Earlier", due: 1)
        worry.answer(outcome, at: Self.now)
        return worry
    }

    @Test
    func `it starts on the oldest worry due, with nothing picked`() {
        let older = worry("Older", due: 20)
        let newer = worry("Newer", due: 24)

        let model = CheckBackViewModel(due: [newer, older], all: [newer, older])

        #expect(model.current === older)
        #expect(model.answer == nil)
        #expect(model.hasNext)
    }

    @Test
    func `an answer is saved with when it was given`() {
        let due = worry("I'll be exhausted", due: 24)
        let model = CheckBackViewModel(due: [due], all: [due])
        var saves = 0

        model.pick(.outcome(.hardButCoped))
        model.finish(now: Self.now, calendar: Self.calendar) { saves += 1 }

        #expect(due.outcome == .hardButCoped)
        #expect(due.answeredAt == Self.now)
        #expect(saves == 1)
        #expect(model.isFinished)
    }

    /// Too soon to tell isn't an answer: the worry waits again, from today.
    @Test(arguments: [(ParkWait.tomorrow, 26), (.inThreeDays, 28)])
    func `too soon to tell moves the check-back on`(wait: ParkWait, day: Int) {
        let due = worry("I'll be exhausted", due: 24)
        let model = CheckBackViewModel(due: [due], all: [due])

        model.pick(.tooSoon)
        model.again = wait
        model.finish(now: Self.now, calendar: Self.calendar) {}

        #expect(due.outcome == nil)
        #expect(due.checkBackAt == ParkItViewModelTests.day(day))
    }

    @Test
    func `finishing without an answer leaves the worry waiting`() {
        let due = worry("I'll be exhausted", due: 24)
        let model = CheckBackViewModel(due: [due], all: [due])

        model.finish(now: Self.now, calendar: Self.calendar) {}

        #expect(due.outcome == nil)
        #expect(due.checkBackAt == ParkItViewModelTests.day(24))
        #expect(model.isFinished)
    }

    @Test
    func `after an answer, the next worry due follows`() {
        let first = worry("First", due: 20)
        let second = worry("Second", due: 22)
        let model = CheckBackViewModel(due: [first, second], all: [first, second])
        model.pick(.outcome(.turnedOutFine))

        model.next(now: Self.now, calendar: Self.calendar) {}

        #expect(first.outcome == .turnedOutFine)
        #expect(model.current === second)
        #expect(model.answer == nil)
        #expect(!model.hasNext)
    }

    /// The count needs a few answers to mean something.
    @Test
    func `turned out fine counts the worries that did, from three answers`() {
        let due = worry("I'll be exhausted", due: 24)
        let few = CheckBackViewModel(due: [due], all: [due, answered(.turnedOutFine)])
        few.pick(.outcome(.turnedOutFine))
        #expect(few.reply.map { String(localized: $0) } == "Noted.")

        let earlier = [answered(.turnedOutFine), answered(.asBadAsFeared), answered(.hardButCoped)]
        let model = CheckBackViewModel(due: [due], all: [due] + earlier)
        model.pick(.outcome(.turnedOutFine))
        #expect(model.reply.map { String(localized: $0) }
            == "Noted. That's 2 of the 4 worries you've parked that turned out fine.")
    }

    @Test(arguments: [
        (
            CheckBackAnswer.outcome(.hardButCoped),
            "You got through it. Worth remembering next time this worry shows up.",
        ),
        (.outcome(.asBadAsFeared), "That sounds hard. Thanks for checking back honestly."),
        (.tooSoon, "No problem. When should we ask again?"),
    ])
    func `each answer has its reply`(answer: CheckBackAnswer, reply: String) {
        let due = worry("I'll be exhausted", due: 24)
        let model = CheckBackViewModel(due: [due], all: [due])

        model.pick(answer)

        #expect(model.reply.map { String(localized: $0) } == reply)
    }

    @Test
    func `as bad as feared offers Be kind`() {
        let due = worry("I'll be exhausted", due: 24)
        let model = CheckBackViewModel(due: [due], all: [due])
        #expect(!model.offersBeKind)

        model.pick(.outcome(.asBadAsFeared))

        #expect(model.offersBeKind)
    }
}
