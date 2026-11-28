import SwiftUI

/// How do you feel now, with a reply for the answer and, for Lighter, the person's own record; then Put it into words,
/// Done and Do it again.
struct CuriousFinishView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let model: ToolRunViewModel
    let close: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                if model.asksHowItFelt {
                    VStack(spacing: 8) {
                        CuriousArt(isMoving: false)
                            .frame(width: 64, height: 64)
                        Text(LocalizedStringResource("tool.finish.title", defaultValue: "How do you feel now?"))
                            .font(.theme(.title))
                            .accessibilityAddTraits(.isHeader)
                        Text(LocalizedStringResource(
                            "tool.curious.finish.detail",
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
                        Text(outcome.curiousReply)
                            .font(.theme(.callout))
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                        if let tally = model.lighterTally {
                            Text(Self.styled(tally.curiousSentence))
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

                Button {
                    model.start(.noteIt, now: .now)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "text.alignleft")
                            .font(.system(size: 18, weight: .semibold))
                            .frame(width: 40, height: 40)
                            .background(.theme(.stageSoft), in: .rect(cornerRadius: 12))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedStringResource(
                                "tool.curious.putIntoWords",
                                defaultValue: "Put it into words",
                            ))
                            .font(.theme(.headline))
                            Text(LocalizedStringResource(
                                "tool.curious.putIntoWords.detail",
                                defaultValue: "Note what you noticed, in a line or two",
                            ))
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
            .padding(.horizontal, 20)
            .padding(.top, 48)
            .animation(.easeOut(duration: 0.3), value: model.outcome)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 4) {
                Button(action: close) {
                    Text(LocalizedStringResource("tool.finish.done", defaultValue: "Done"))
                        .font(.theme(.headline))
                        .foregroundStyle(.theme(.textOnAccent))
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(.theme(.accent), in: .capsule)
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                Button {
                    model.again(now: .now)
                } label: {
                    Text(LocalizedStringResource("tool.curious.again", defaultValue: "Do it again"))
                        .font(.theme(.callout))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(.theme(.stage))
        }
    }

    /// The count in the person's own ink, the rest in the secondary one.
    private static func styled(_ sentence: AttributedString) -> AttributedString {
        var text = sentence
        for run in text.runs where run.inlinePresentationIntent?.contains(.stronglyEmphasized) == true {
            text[run.range].foregroundColor = Color.theme(.stageInk)
        }
        return text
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
