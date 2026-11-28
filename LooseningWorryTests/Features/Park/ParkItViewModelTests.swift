import Foundation
@testable import LooseningWorry
import Testing

/// Park a worry: the worry in one sentence, then a small step or a day to check back.
@MainActor
struct ParkItViewModelTests {
    @Test
    func `the worry has to be written before going on, and spaces alone don't count`() {
        let model = ParkItViewModel()
        #expect(model.step == .worry)

        model.worry = "   "
        #expect(!model.canContinue)
        model.next()
        #expect(model.step == .worry)

        model.worry = "  I'll be exhausted for tomorrow's presentation\n"
        #expect(model.canContinue)
        model.next()
        #expect(model.step == .choice)
        // Played back as written, without the stray spaces.
        #expect(model.writtenWorry == "I'll be exhausted for tomorrow's presentation")
    }

    /// Weeks start on Monday here, as in Australia; the dates follow the person's own calendar.
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Australia/Sydney") ?? .gmt
        calendar.locale = Locale(identifier: "en_AU")
        return calendar
    }()

    /// Wednesday 25 November 2026, 9:40 pm.
    static let now = calendar.date(from: DateComponents(year: 2026, month: 11, day: 25, hour: 21, minute: 40)) ?? .now

    static func day(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day)) ?? .now
    }

    private func onChoice() -> ParkItViewModel {
        let model = ParkItViewModel()
        model.worry = "  I'll be exhausted for tomorrow's presentation "
        model.next()
        return model
    }

    /// A step's check-back is fixed: three days on, from the start of that day.
    @Test
    func `a step is saved with its worry and checked back in 3 days`() throws {
        let model = onChoice()
        model.chooseStep()
        #expect(model.step == .step)
        model.stepText = " Run through the first two slides at lunch "
        var saved: [ParkedWorry] = []

        model.save(now: Self.now, calendar: Self.calendar) { saved.append($0) }

        let worry = try #require(saved.first)
        #expect(saved.count == 1)
        #expect(worry.text == "I'll be exhausted for tomorrow's presentation")
        #expect(worry.stepText == "Run through the first two slides at lunch")
        #expect(worry.checkBackAt == Self.day(28))
        #expect(model.step == .done)
    }

    @Test
    func `a step needs its words before it can be saved`() {
        let model = onChoice()
        model.chooseStep()
        model.stepText = "  "
        var saved: [ParkedWorry] = []

        model.save(now: Self.now, calendar: Self.calendar) { saved.append($0) }

        #expect(!model.canSave)
        #expect(saved.isEmpty)
        #expect(model.step == .step)
    }

    @Test(arguments: [(ParkWait.tomorrow, 26), (.inThreeDays, 28), (.inAWeek, 2)])
    func `a parked worry is checked back on the day picked`(wait: ParkWait, day: Int) throws {
        let model = onChoice()
        model.choosePark()
        #expect(model.step == .park)
        model.wait = wait
        var saved: [ParkedWorry] = []

        model.save(now: Self.now, calendar: Self.calendar) { saved.append($0) }

        let worry = try #require(saved.first)
        let expected = day == 2
            ? Self.calendar.date(from: DateComponents(year: 2026, month: 12, day: 2))
            : Self.day(day)
        #expect(worry.checkBackAt == expected)
        #expect(worry.stepText == nil)
    }

    @Test
    func `parking starts on in 3 days`() {
        #expect(onChoice().wait == .inThreeDays)
    }

    @Test
    func `a worry parked from Nice catch keeps its loop`() throws {
        let loop = Loop(
            trigger: OptionChoice(.tryingToSleep, label: "Trying to sleep"),
            behavior: OptionChoice(.overthought, label: "Overthought it"),
            result: OptionChoice(.moreWorry, label: "More worry"),
        )
        let model = ParkItViewModel(loop: loop)
        model.worry = "I'll be exhausted"
        model.next()
        model.choosePark()
        var saved: [ParkedWorry] = []

        model.save(now: Self.now, calendar: Self.calendar) { saved.append($0) }

        #expect(try #require(saved.first).loop === loop)
    }

    @Test
    func `if saving fails, it stays to try again, and saves just once`() {
        struct Failed: Error {}
        let model = onChoice()
        model.choosePark()
        var saved: [ParkedWorry] = []

        model.save(now: Self.now, calendar: Self.calendar) { _ in throw Failed() }
        #expect(model.saveFailed)
        #expect(model.step == .park)

        model.save(now: Self.now, calendar: Self.calendar) { saved.append($0) }
        model.save(now: Self.now, calendar: Self.calendar) { saved.append($0) }
        #expect(!model.saveFailed)
        #expect(saved.count == 1)
    }

    /// From Wednesday: tomorrow, then the weekday within the week, then "next" for the same weekday a week on.
    @Test(arguments: [
        (ParkWait.tomorrow, "Parked until tomorrow"),
        (.inThreeDays, "Parked until Saturday"),
        (.inAWeek, "Parked until next Wednesday"),
    ])
    func `once parked, the title says until when`(wait: ParkWait, title: String) {
        let model = onChoice()
        model.choosePark()
        model.wait = wait

        model.save(now: Self.now, calendar: Self.calendar) { _ in }

        #expect(model.doneTitle(now: Self.now, calendar: Self.calendar).map { String(localized: $0) } == title)
    }

    @Test
    func `once a step is saved, it says when the worry will be asked about`() {
        let model = onChoice()
        model.chooseStep()
        model.stepText = "Run through the slides"

        model.save(now: Self.now, calendar: Self.calendar) { _ in }

        #expect(model.doneTitle(now: Self.now, calendar: Self.calendar).map { String(localized: $0) } == "Step saved")
        #expect(model.doneText(now: Self.now, calendar: Self.calendar).map { String(localized: $0) }
            == "It's in your next steps. On Saturday we'll ask how the worry turned out.")
    }

    @Test
    func `before saving there's no done title`() {
        #expect(onChoice().doneTitle(now: Self.now, calendar: Self.calendar) == nil)
    }

    // MARK: - Notifications

    @Test(arguments: [
        (ReminderPermission.allowed, true, 0, false),
        (.notAsked, true, 1, false),
        (.notAsked, false, 1, true),
        (.denied, true, 0, true),
    ])
    func `parking asks for notifications once, and says when they're off`(
        permission: ReminderPermission,
        allows: Bool,
        asks: Int,
        isOff: Bool,
    ) async {
        let scheduler = FakeReminderScheduler()
        scheduler.permission = permission
        scheduler.allowsWhenAsked = allows
        let model = onChoice()
        model.choosePark()
        model.save(now: Self.now, calendar: Self.calendar) { _ in }

        await model.checkNotifications(with: scheduler)

        #expect(scheduler.askCount == asks)
        #expect(model.notificationsOff == isOff)
        #expect(model.notificationsNote.map { String(localized: $0) }
            == (isOff ? "Notifications are off, so you'll find it on Home." : nil))
    }
}
