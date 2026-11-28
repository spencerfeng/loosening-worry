import Foundation
@testable import LooseningWorry
import Testing

/// Get curious's nine lines: Short speaks five of them, Full all nine, each followed by its pause.
struct CuriousScriptTests {
    @Test
    func `a Short session speaks lines 1, 3, 5, 8 and 9, with Short's pauses`() {
        let steps = CuriousScript.steps(for: .short)

        #expect(steps.map(\.line) == [1, 3, 5, 8, 9])
        #expect(steps.map(\.pause) == [4, 22, 22, 12, 4].map(Duration.seconds))
    }

    @Test
    func `a Full session speaks all nine lines, with Full's pauses`() {
        let steps = CuriousScript.steps(for: .full)

        #expect(steps.map(\.line) == Array(1 ... 9))
        #expect(steps.map(\.pause) == [6, 10, 20, 20, 20, 20, 20, 12, 6].map(Duration.seconds))
    }

    @Test
    func `each line has its clip and the caption the voice says`() throws {
        let first = try #require(CuriousScript.steps(for: .full).first)
        let last = try #require(CuriousScript.steps(for: .full).last)

        #expect(first.clip == "curious_01")
        #expect(String(localized: first.caption) == "You noticed the worry. That's the hardest part.")
        #expect(last.clip == "curious_09")
        #expect(String(localized: last.caption) == "Whatever it's doing now is okay. You can let it be.")
    }
}
