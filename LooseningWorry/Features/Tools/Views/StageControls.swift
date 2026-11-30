import SwiftUI

/// A round button on the stage: Close, the speaker, End, previous and next.
struct StageRoundButton: View {
    let systemImage: String
    let label: LocalizedStringResource
    var size: CGFloat = 44
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: size > 44 ? 20 : 16, weight: .bold))
                .frame(width: size, height: size)
                .background(.theme(.stageSoft), in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }
}

/// A guided tool's finish screen buttons on the stage: Done, and under it a quieter way back into a session.
struct StageFinishBar: View {
    let again: LocalizedStringResource
    let close: () -> Void
    let startAgain: () -> Void

    var body: some View {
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
            Button(action: startAgain) {
                Text(again)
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

extension AttributedString {
    /// A finish screen's tally on the stage: the count in the person's own ink, the rest in the secondary one.
    var inStageInk: AttributedString {
        var text = self
        for run in text.runs where run.inlinePresentationIntent?.contains(.stronglyEmphasized) == true {
            text[run.range].foregroundColor = Color.theme(.stageInk)
        }
        return text
    }
}

extension View {
    /// Brings `model` up to the moment every `interval` while it runs and isn't paused, with the screen locked too.
    func ticking(_ model: ToolRunViewModel, every interval: Duration) -> some View {
        task(id: model.isPaused) {
            while !model.isPaused, model.stage == .running {
                model.tick(now: .now)
                do {
                    try await Task.sleep(for: interval)
                } catch {
                    return
                }
            }
        }
    }
}

/// A guided tool's start screen on the stage: Close, the tool's quiet art, its name and what it's for, its choices,
/// and Begin, which stays in reach while the rest scrolls at large text sizes.
struct StageStartView<Art: View, Choices: View>: View {
    let tool: QuickTool
    let detail: LocalizedStringResource
    let close: () -> Void
    let begin: () -> Void
    @ViewBuilder let art: Art
    @ViewBuilder let choices: Choices

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                StageRoundButton(
                    systemImage: "xmark",
                    label: LocalizedStringResource("tool.close", defaultValue: "Close"),
                    action: close,
                )
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            // As the design has it, the art floats in whatever room the rest leaves; when large text leaves none, it
            // all scrolls instead.
            ViewThatFits(in: .vertical) {
                VStack(alignment: .leading, spacing: 0) {
                    Spacer(minLength: 12)
                    artFrame
                    Spacer(minLength: 12)
                    words
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        artFrame
                            .padding(.vertical, 12)
                        words
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12)
                }
                .scrollBounceBehavior(.basedOnSize)
            }

            Button(action: begin) {
                Label {
                    Text(LocalizedStringResource("tool.guided.begin", defaultValue: "Begin"))
                } icon: {
                    Image(systemName: "play.fill")
                }
                .font(.theme(.headline))
                .foregroundStyle(.theme(.textOnAccent))
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(.theme(.accent), in: .capsule)
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }

    private var artFrame: some View {
        art
            .frame(maxWidth: 150, maxHeight: 150)
            .frame(maxWidth: .infinity)
    }

    /// The tool's name and what it's for, then its choices.
    private var words: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(LocalizedStringResource("tool.guided.quickTool", defaultValue: "Quick tool"))
                    .font(.theme(.subheadline))
                    .foregroundStyle(.theme(.stageInkSecondary))
                Text(tool.name)
                    .font(.theme(.title))
                    .accessibilityAddTraits(.isHeader)
                Text(detail)
                    .font(.theme(.body))
                    .foregroundStyle(.theme(.stageInkSecondary))
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 14) {
                choices
            }
        }
    }
}

/// A small label over every option, the chosen one filled in, and a line of help under them. The options sit in a
/// row, or one under another when the text is too large for them to fit.
struct StageChoiceRow<Option: Hashable>: View {
    let label: LocalizedStringResource
    let options: [Option]
    let chosen: Option
    let note: LocalizedStringResource
    let name: (Option) -> LocalizedStringResource
    let choose: (Option) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.theme(.footnote))
                .foregroundStyle(.theme(.stageInkSecondary))
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 4) { buttons }
                VStack(spacing: 4) { buttons }
            }
            .padding(4)
            .background(.theme(.stageSoft), in: .rect(cornerRadius: 22))
            // One group named by its label, so VoiceOver says which choice an option belongs to however it's reached.
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(label))
            Text(note)
                .font(.theme(.footnote))
                .foregroundStyle(.theme(.stageInkSecondary))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var buttons: some View {
        ForEach(options, id: \.self) { option in
            let isChosen = option == chosen
            Button {
                choose(option)
            } label: {
                Text(name(option))
                    .font(.theme(.callout))
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(.theme(isChosen ? .stage : .stageInk))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(isChosen ? Color.theme(.stageInk) : .clear, in: .rect(cornerRadius: 18))
                    .contentShape(.rect(cornerRadius: 18))
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isChosen ? .isSelected : [])
        }
    }
}

/// With voice or Silent, the same two choices for every guided tool, with the tool's own help for each.
struct StageSoundRow: View {
    let isSilent: Bool
    let voiceNote: LocalizedStringResource
    let silentNote: LocalizedStringResource
    let choose: (Bool) -> Void

    var body: some View {
        StageChoiceRow(
            label: LocalizedStringResource("tool.guided.sound", defaultValue: "Sound"),
            options: [false, true],
            chosen: isSilent,
            note: isSilent ? silentNote : voiceNote,
            name: {
                $0
                    ? LocalizedStringResource("tool.guided.sound.silent", defaultValue: "Silent")
                    : LocalizedStringResource("tool.guided.sound.voice", defaultValue: "With voice")
            },
            choose: choose,
        )
    }
}
