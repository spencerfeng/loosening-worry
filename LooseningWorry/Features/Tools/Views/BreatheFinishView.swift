import SwiftUI

/// How do you feel now, with a reply for the answer and, for Lighter, the person's own record; after About the same or
/// Heavier, Get curious to try next; then Done and Another minute.
struct BreatheFinishView: View {
    let model: ToolRunViewModel
    let close: () -> Void

    var body: some View {
        StageFinishView(
            model: model,
            again: LocalizedStringResource("tool.breathe.anotherMinute", defaultValue: "Another minute"),
            close: close,
            startAgain: { model.anotherMinute(now: .now) },
            reply: \.breatheReply,
            tally: { $0 == .lighter ? model.lighterTally?.breatheSentence : nil },
            art: { BreatheArt(size: 1) },
            next: {
                if model.suggestedTool == .curious {
                    StageToolCard(
                        systemImage: "magnifyingglass",
                        title: QuickTool.curious.name,
                        detail: LocalizedStringResource(
                            "tool.breathe.tryCurious.detail",
                            defaultValue: "Look at the feeling itself, 90 sec",
                        ),
                    ) {
                        model.start(.curious, now: .now)
                    }
                }
            },
        )
    }
}

private extension ToolOutcome {
    /// The finish screen's reply for Breathe.
    var breatheReply: LocalizedStringResource {
        switch self {
        case .lighter:
            LocalizedStringResource(
                "tool.breathe.finish.lighter",
                defaultValue: "Your body got the message. Slow breaths out really do settle it.",
            )
        case .same:
            LocalizedStringResource(
                "tool.breathe.finish.same",
                defaultValue: "That’s fine. Breathing slowly still helps, even when it doesn’t feel like much.",
            )
        case .heavier:
            LocalizedStringResource(
                "tool.breathe.finish.heavier",
                defaultValue: """
                Some moments are just hard, and that’s okay. Looking at the feeling might help more than breathing \
                past it.
                """,
            )
        }
    }
}
