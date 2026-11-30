import Foundation
@testable import LooseningWorry
import Testing

struct LighterTallyTests {
    /// The bold runs are the ones the card restyles; grouped by emphasis alone, as each number is a run of its own.
    private func boldRuns(in text: AttributedString) -> [String] {
        text.runs[\.inlinePresentationIntent]
            .filter { $0.0?.contains(.stronglyEmphasized) == true }
            .map { String(text[$0.1].characters) }
    }

    @Test
    func `the sentence names the tool and the count, both in bold`() {
        let text = LighterTally(lighter: 5, total: 7).sentence(naming: .curious)

        #expect(String(text.characters) == "Get curious has left you lighter 5\u{00A0}of\u{00A0}7 times.")
        #expect(boldRuns(in: text) == ["Get curious", "5\u{00A0}of\u{00A0}7"])
    }

    /// The source's own wording always says "times"; "time" comes only from the catalog's plural.
    @Test
    func `one run reads as one time`() {
        let text = LighterTally(lighter: 1, total: 1).sentence(naming: .breathe)

        #expect(String(text.characters) == "Breathe has left you lighter 1\u{00A0}of\u{00A0}1 time.")
        #expect(boldRuns(in: text) == ["Breathe", "1\u{00A0}of\u{00A0}1"])
    }

    @Test
    func `for Get curious it says felt lighter, of your last times`() {
        let text = LighterTally(lighter: 5, total: 7).curiousSentence

        #expect(String(text.characters) == "Getting curious felt lighter 5 of your last\u{00A0}7 times.")
        #expect(boldRuns(in: text) == ["5 of your last\u{00A0}7"])
    }

    @Test
    func `for Get curious the singular comes from the catalog too`() {
        let text = LighterTally(lighter: 1, total: 1).curiousSentence

        #expect(String(text.characters) == "Getting curious felt lighter 1 of your last\u{00A0}1 time.")
    }

    @Test
    func `for Breathe it says breathing felt lighter, of your last times`() {
        let text = LighterTally(lighter: 4, total: 6).breatheSentence

        #expect(String(text.characters) == "Breathing felt lighter 4 of your last\u{00A0}6 times.")
        #expect(boldRuns(in: text) == ["4 of your last\u{00A0}6"])
    }

    @Test
    func `for Breathe the singular comes from the catalog too`() {
        let text = LighterTally(lighter: 1, total: 1).breatheSentence

        #expect(String(text.characters) == "Breathing felt lighter 1 of your last\u{00A0}1 time.")
    }
}
