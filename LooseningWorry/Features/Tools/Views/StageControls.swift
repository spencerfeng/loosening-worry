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
