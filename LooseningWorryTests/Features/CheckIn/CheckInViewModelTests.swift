@testable import LooseningWorry
import Testing

/// The check-in sheet: how it feels, then any words and areas, then Done.
@MainActor
struct CheckInViewModelTests {
    @Test
    func `the words appear, and Done is available, once a level is picked`() {
        let model = CheckInViewModel()
        #expect(model.words.isEmpty)
        #expect(!model.canFinish)

        model.choose(.unpleasant)

        #expect(model.words == Feeling.words(for: .unpleasant))
        #expect(model.canFinish)
    }

    /// Opened from a level on Home, the sheet starts with it picked and its words showing.
    @Test
    func `a check-in started at a level has it picked, with its words`() {
        let model = CheckInViewModel(startingAt: .veryUnpleasant)

        #expect(model.pleasantness == .veryUnpleasant)
        #expect(model.words == Feeling.words(for: .veryUnpleasant))
        #expect(model.canFinish)
    }

    @Test
    func `words and areas toggle on and off and keep the order they were picked in`() {
        let model = CheckInViewModel()
        model.choose(.unpleasant)

        model.toggle(Feeling.stressed)
        model.toggle(Feeling.worried)
        model.toggle(Feeling.stressed)
        model.toggle(CheckInArea.sleep)
        model.toggle(CheckInArea.work)

        #expect(model.feelings == [.worried])
        #expect(model.areas == [.sleep, .work])
    }

    /// Each level offers its own words, so a word picked for another would be left out of sight.
    @Test
    func `picking another level clears the words but keeps the areas`() {
        let model = CheckInViewModel()
        model.choose(.unpleasant)
        model.toggle(Feeling.worried)
        model.toggle(CheckInArea.money)

        model.choose(.unpleasant)
        #expect(model.feelings == [.worried])

        model.choose(.veryUnpleasant)
        #expect(model.feelings.isEmpty)
        #expect(model.areas == [.money])
    }

    @Test
    func `tapping Done saves how it feels, the words and the areas, then shows what to try`() throws {
        let model = CheckInViewModel()
        model.choose(.veryUnpleasant)
        model.toggle(Feeling.lonely)
        model.toggle(CheckInArea.family)
        var stored: [CheckIn] = []

        model.finish { stored.append($0) }

        let saved = try #require(stored.only)
        #expect(saved.pleasantness == .veryUnpleasant)
        #expect(saved.feelings == [.lonely])
        #expect(saved.areas == [.family])
        #expect(model.suggestion?.tools == [.beKind, .breathe])
    }

    @Test
    func `tapping Done does nothing before a level is picked`() {
        let model = CheckInViewModel()
        var stored: [CheckIn] = []

        model.finish { stored.append($0) }

        #expect(stored.isEmpty)
        #expect(model.suggestion == nil)
    }

    @Test
    func `if saving fails, the sheet stays to try again, and saves just once`() {
        struct Failed: Error {}
        let model = CheckInViewModel()
        model.choose(.neutral)
        var stored: [CheckIn] = []

        model.finish { _ in throw Failed() }
        #expect(model.saveFailed)
        #expect(model.suggestion == nil)

        model.finish { stored.append($0) }
        model.finish { stored.append($0) }
        #expect(!model.saveFailed)
        #expect(model.suggestion != nil)
        #expect(stored.count == 1)
    }

    @Test
    func `once checked in, the chips say how it felt, then each word and area in the order picked`() {
        let model = CheckInViewModel()
        model.choose(.unpleasant)
        model.toggle(Feeling.worried)
        model.toggle(Feeling.stressed)
        model.toggle(CheckInArea.work)

        model.finish { _ in }

        #expect(model.summary == ["Feeling bad", "Worried", "Stressed", "Work"])
    }

    @Test(arguments: [
        (Pleasantness.veryUnpleasant, "Thanks for noticing. If you want, try one of these for a minute."),
        (.unpleasant, "Thanks for noticing. If you want, try one of these for a minute."),
        (.neutral, "Noted. Checking in when things are just okay helps you see the pattern too."),
        (.pleasant, "Noted. It helps to notice the good moments as well."),
        (.veryPleasant, "Noted. It helps to notice the good moments as well."),
    ])
    func `the line under the chips fits how it felt`(pleasantness: Pleasantness, line: String) {
        let model = CheckInViewModel()
        model.choose(pleasantness)

        model.finish { _ in }

        #expect(model.closingLine.map { String(localized: $0) } == line)
    }

    @Test
    func `before a level is picked there are no chips or line`() {
        let model = CheckInViewModel()

        #expect(model.summary.isEmpty)
        #expect(model.closingLine == nil)
    }

    /// The sheet shows what was saved, so nothing picked after Done may change it.
    @Test
    func `once saved, the level, words and areas can't change`() {
        let model = CheckInViewModel()
        model.choose(.unpleasant)
        model.toggle(Feeling.worried)
        model.finish { _ in }

        model.choose(.pleasant)
        model.toggle(Feeling.worried)
        model.toggle(CheckInArea.sleep)

        #expect(model.pleasantness == .unpleasant)
        #expect(model.feelings == [.worried])
        #expect(model.areas.isEmpty)
        #expect(model.summary == ["Feeling bad", "Worried"])
    }

    @Test
    func `each failed save leaves the note up, until one works`() {
        struct Failed: Error {}
        let model = CheckInViewModel()
        model.choose(.neutral)

        model.finish { _ in throw Failed() }
        model.finish { _ in throw Failed() }
        #expect(model.saveFailed)

        model.finish { _ in }
        #expect(!model.saveFailed)
    }
}
