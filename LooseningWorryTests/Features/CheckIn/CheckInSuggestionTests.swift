@testable import LooseningWorry
import Testing

struct CheckInSuggestionTests {
    private func suggestion(_ pleasantness: Pleasantness, feelings: [Feeling]) -> CheckInSuggestion {
        CheckInSuggestion(for: CheckInAnswer(pleasantness: pleasantness, feelings: feelings))
    }

    @Test(arguments: [Pleasantness.neutral, .pleasant, .veryPleasant])
    func `a neutral or pleasant feeling gets no tool`(pleasantness: Pleasantness) {
        let result = suggestion(pleasantness, feelings: [.worried, .stressed])

        #expect(result.tools.isEmpty)
    }

    /// Worry is met with curiosity, self-judgment with kindness, heat with noting, and tiredness with breath.
    @Test(arguments: [
        ([Feeling.anxious, .worried, .stressed, .overwhelmed], QuickTool.curious),
        ([.ashamed, .guilty, .sad, .lonely, .hopeless], .beKind),
        ([.angry, .frustrated], .noteIt),
        ([.drained], .breathe),
    ])
    func `each kind of unpleasant word suggests its own tool`(feelings: [Feeling], tool: QuickTool) {
        for pleasantness in [Pleasantness.veryUnpleasant, .unpleasant] {
            for feeling in feelings {
                #expect(suggestion(pleasantness, feelings: [feeling]).tools.first == tool)
            }
        }
    }

    @Test(arguments: [[Feeling](), [.indifferent, .calm]])
    func `an unpleasant feeling with no telling word suggests Get curious`(feelings: [Feeling]) {
        #expect(suggestion(.unpleasant, feelings: feelings).tools.first == .curious)
    }

    @Test
    func `when words point to different tools, the one most of them point to wins`() {
        let result = suggestion(.unpleasant, feelings: [.angry, .ashamed, .guilty])

        #expect(result.tools.first == .beKind)
    }

    /// A tie goes to worry, then self-judgment, then heat, then tiredness, whatever order the words were picked in.
    @Test(arguments: [
        ([Feeling.angry, .anxious], QuickTool.curious),
        ([.drained, .sad], .beKind),
        ([.drained, .frustrated], .noteIt),
        ([.frustrated, .lonely, .worried], .curious),
        ([.angry, .sad], .beKind),
    ])
    func `a tie goes to worry, then self-judgment, then heat, then tiredness`(feelings: [Feeling], tool: QuickTool) {
        #expect(suggestion(.unpleasant, feelings: feelings).tools.first == tool)
    }

    /// Breathe suits any unpleasant moment, so it comes second, unless the words already point to it.
    @Test(arguments: [
        ([Feeling.worried], [QuickTool.curious, .breathe]),
        ([.lonely], [.beKind, .breathe]),
        ([.angry], [.noteIt, .breathe]),
        ([.drained], [.breathe, .curious]),
    ])
    func `an unpleasant feeling offers two tools, Breathe second unless it comes first`(
        feelings: [Feeling],
        tools: [QuickTool],
    ) {
        #expect(suggestion(.veryUnpleasant, feelings: feelings).tools == tools)
    }
}
