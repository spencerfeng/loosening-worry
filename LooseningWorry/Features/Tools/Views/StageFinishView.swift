import SwiftUI

/// A guided tool's finish screen on the stage: How do you feel now, with the tool's reply to the answer and, where it
/// has one, the person's own record; the loop saved, if any; what to try next; then Done and a way back in.
struct StageFinishView<Art: View, Next: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let model: ToolRunViewModel
    /// The way back in under Done: "Do it again" or "Another minute".
    let again: LocalizedStringResource
    let close: () -> Void
    let startAgain: () -> Void
    /// The tool's reply to each answer.
    let reply: (ToolOutcome) -> LocalizedStringResource
    /// The person's record under the reply, if the tool shows one for this answer.
    let tally: (ToolOutcome) -> AttributedString?
    @ViewBuilder let art: Art
    @ViewBuilder let next: Next

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                if model.asksHowItFelt {
                    VStack(spacing: 8) {
                        art
                            .frame(width: 64, height: 64)
                        Text(LocalizedStringResource("tool.finish.title", defaultValue: "How do you feel now?"))
                            .font(.theme(.title))
                            .accessibilityAddTraits(.isHeader)
                        Text(LocalizedStringResource(
                            "tool.guided.finish.detail",
                            defaultValue: "Compared with when you started.",
                        ))
                        .font(.theme(.body))
                        .foregroundStyle(.theme(.stageInkSecondary))
                    }
                    .multilineTextAlignment(.center)

                    OutcomePicker(outcome: model.outcome, style: .stage) { model.choose($0) }
                }

                if let failure = model.saveFailure {
                    Text(failure == .session
                        ? LocalizedStringResource("tool.finish.notSaved", defaultValue: "Couldn't save this session.")
                        : LocalizedStringResource(
                            "tool.finish.answerNotSaved",
                            defaultValue: "Couldn't save your answer.",
                        ))
                        .font(.theme(.footnote))
                        .foregroundStyle(.theme(.stageInkSecondary))
                }

                if let outcome = model.outcome {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(reply(outcome))
                            .font(.theme(.callout))
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                        if let tally = tally(outcome) {
                            Text(tally.inStageInk)
                                .font(.theme(.caption))
                                .foregroundStyle(.theme(.stageInkSecondary))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(.theme(.stageCard), in: .rect(cornerRadius: 20))
                    .id(outcome)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 8)))
                    .accessibilityElement(children: .combine)
                }

                if let loop = model.meetingLoop {
                    SavedLoopCard(loop: loop)
                }

                next
            }
            .padding(.horizontal, 20)
            .padding(.top, 48)
            .animation(.easeOut(duration: 0.3), value: model.outcome)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StageFinishBar(again: again, close: close, startAgain: startAgain)
        }
    }
}

/// A card on the stage that opens another tool: its icon, its name and a line about it.
struct StageToolCard: View {
    let systemImage: String
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 40, height: 40)
                    .background(.theme(.stageSoft), in: .rect(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.theme(.headline))
                    Text(detail)
                        .font(.theme(.caption))
                        .foregroundStyle(.theme(.stageInkSecondary))
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.theme(.stageInkSecondary))
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
            .frame(minHeight: 64)
            .background(.theme(.stageCard), in: .rect(cornerRadius: 18))
            .contentShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }
}
