/// What the check-in offers after the person has named how they feel.
struct CheckInSuggestion: Equatable {
    /// The two tools to try, the one the words point to first; empty when there's nothing to ease.
    let tools: [QuickTool]

    init(for answer: CheckInAnswer) {
        guard answer.pleasantness.isUnpleasant else {
            tools = []
            return
        }
        let first = Self.tool(for: answer.feelings)
        // Breathe suits any unpleasant moment, so it comes second, unless the words already point to it.
        tools = [first, first == .breathe ? .curious : .breathe]
    }

    /// The tool most of the words point to. Curiosity suits any unpleasant feeling, so it stands in when no word
    /// points anywhere.
    private static func tool(for feelings: [Feeling]) -> QuickTool {
        let votes = Dictionary(feelings.compactMap { pointsTo[$0] }.map { ($0, 1) }, uniquingKeysWith: +)
        guard !votes.isEmpty else { return .curious }
        // `max` keeps the first of equals, so walking in priority order settles a tie.
        return tieOrder.max { votes[$0, default: 0] < votes[$1, default: 0] } ?? .curious
    }

    /// Worry first, as it's what the app is for; then self-judgment, heat and tiredness.
    private static let tieOrder: [QuickTool] = [.curious, .beKind, .noteIt, .breathe]

    /// Worry is met with curiosity, self-judgment with kindness, heat with noting, and tiredness with breath.
    private static let pointsTo: [Feeling: QuickTool] = [
        .anxious: .curious, .worried: .curious, .stressed: .curious, .overwhelmed: .curious,
        .ashamed: .beKind, .guilty: .beKind, .sad: .beKind, .lonely: .beKind, .hopeless: .beKind,
        .angry: .noteIt, .frustrated: .noteIt,
        .drained: .breathe,
    ]
}
