import Foundation
@testable import LooseningWorry
import Testing

struct NiceCatchTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    /// Loops of the sample trigger and habit, an hour apart, oldest first, one per result.
    private static func loops(_ results: [StarterID]) -> [Loop] {
        results.enumerated().map { hour, result in
            .sample(
                result: OptionChoice(result, label: String(localized: result.label)),
                createdAt: start.addingTimeInterval(Double(hour) * 3600),
            )
        }
    }

    private static func niceCatch(_ results: [StarterID]) throws -> NiceCatch {
        let history = loops(results)
        return try NiceCatch(loop: #require(history.last), history: history)
    }

    @Test
    func `shows the loop's three answers`() throws {
        let niceCatch = try Self.niceCatch([.moreWorry])

        #expect(niceCatch.chips == ["Work", "Overthought it", "More worry"])
    }

    /// The urge has passed and the person may still be stirred up, so Nice catch offers something for right now.
    @Test
    func `the tool to try now is Breathe`() {
        #expect(NiceCatch.suggestion == .breathe)
    }

    /// One loop is nothing to compare with.
    @Test
    func `the last times appear once this trigger has led to this habit twice`() throws {
        #expect(try Self.niceCatch([.moreWorry]).lastTimes == nil)
        #expect(try Self.niceCatch([.moreWorry, .littleRelief]).lastTimes?.outcomes == [.noBetter, .relief])
    }

    /// Behaviors that usually carry a specific fear of what might happen.
    @Test(arguments: [
        StarterID.overthought, .keptChecking, .askedForReassurance, .searchedOnline, .overPrepared, .avoidedIt,
        .putItOff,
    ])
    func `a habit driven by what might happen offers Park it`(behavior: StarterID) {
        let loop = Loop(
            trigger: OptionChoice(.work, label: "Work"),
            behavior: OptionChoice(behavior, label: String(localized: behavior.label)),
            result: OptionChoice(.moreWorry, label: "More worry"),
        )

        #expect(NiceCatch(loop: loop, history: [loop]).offersParkIt)
    }

    /// An escape, or the person's own habit, carries no specific fear to park.
    @Test(arguments: [
        OptionChoice(.scrolled, label: "Scrolled"),
        OptionChoice(.snacked, label: "Snacked"),
        OptionChoice(id: "custom.mine", label: "Cleaned the house")
    ])
    func `other habits don't offer Park it`(behavior: OptionChoice) {
        let loop = Loop(
            trigger: OptionChoice(.work, label: "Work"),
            behavior: behavior,
            result: OptionChoice(.moreWorry, label: "More worry"),
        )

        #expect(!NiceCatch(loop: loop, history: [loop]).offersParkIt)
    }
}
