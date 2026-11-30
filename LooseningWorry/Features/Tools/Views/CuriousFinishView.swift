import SwiftUI

/// How do you feel now, with a reply for the answer and, for Lighter, the person's own record; then Put it into words,
/// Done and Do it again.
struct CuriousFinishView: View {
    let model: ToolRunViewModel
    let close: () -> Void

    var body: some View {
        StageFinishView(
            model: model,
            again: LocalizedStringResource("tool.curious.again", defaultValue: "Do it again"),
            close: close,
            startAgain: { model.again(now: .now) },
            reply: \.curiousReply,
            tally: { _ in model.lighterTally?.curiousSentence },
            art: { CuriousArt(isMoving: false) },
            next: {
                StageToolCard(
                    systemImage: "text.alignleft",
                    title: LocalizedStringResource("tool.curious.putIntoWords", defaultValue: "Put it into words"),
                    detail: LocalizedStringResource(
                        "tool.curious.putIntoWords.detail",
                        defaultValue: "Note what you noticed, in a line or two",
                    ),
                ) {
                    model.start(.noteIt, now: .now)
                }
            },
        )
    }
}

private extension ToolOutcome {
    /// The finish screen's reply for Get curious. Drafts for the reviewer.
    var curiousReply: LocalizedStringResource {
        switch self {
        case .lighter:
            LocalizedStringResource(
                "tool.curious.finish.lighter",
                defaultValue: "That's curiosity at work: looking at the feeling felt better than worrying about it.",
            )
        case .same:
            LocalizedStringResource(
                "tool.curious.finish.same",
                defaultValue: "That's fine. Looking without fighting is the practice, and it gets easier.",
            )
        case .heavier:
            LocalizedStringResource(
                "tool.curious.finish.heavier",
                defaultValue: "Some moments are just hard. That's okay. A minute of breathing might help next.",
            )
        }
    }
}
