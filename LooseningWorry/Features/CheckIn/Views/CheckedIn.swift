import SwiftUI

/// After Done: what was named and a line about it, then on the unpleasant side two tools and the way into the logger.
struct CheckedIn: View {
    @AccessibilityFocusState private var isTitleFocused: Bool

    let model: CheckInViewModel
    let suggestion: CheckInSuggestion
    /// Whether VoiceOver moves to the title when it shows; off for the copy measured out of sight.
    let focusesTitle: Bool
    let start: (QuickTool) -> Void
    let logLoop: () -> Void
    let close: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 10) {
                Text(LocalizedStringResource("checkIn.finished.title", defaultValue: "Checked in"))
                    .font(.theme(.title2))
                    .foregroundStyle(.theme(.textPrimary))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($isTitleFocused)
                FlowLayout(spacing: 6, alignment: .center) {
                    ForEach(Array(model.summary.enumerated()), id: \.offset) { _, label in
                        Text(verbatim: label)
                            .font(.theme(.subheadline))
                            .foregroundStyle(.theme(.textSecondary))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(.theme(.surfaceSunken), in: .capsule)
                    }
                }
                // Read once, as a list, rather than chip by chip.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(model.summary.formatted(.list(type: .and))))
                if let line = model.closingLine {
                    Text(line)
                        .font(.theme(.body))
                        .foregroundStyle(.theme(.textSecondary))
                        .lineSpacing(3)
                        .frame(maxWidth: 310)
                }
            }
            .multilineTextAlignment(.center)
            if !suggestion.tools.isEmpty {
                ToolRows(tools: suggestion.tools, start: start)
                Button(action: logLoop) {
                    Text(LocalizedStringResource("checkIn.finished.logLoop", defaultValue: "Caught in a loop? Log it"))
                        .font(.theme(.callout))
                        .foregroundStyle(.theme(.accentText))
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                // A quiet way out: filled gray, so the tools above stay the main choice.
                Button(action: close) {
                    Text(LocalizedStringResource("checkIn.finished.notNow", defaultValue: "Not now"))
                        .font(.theme(.headline))
                        .foregroundStyle(.theme(.textPrimary))
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(.theme(.surfaceSunken), in: .capsule)
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
            } else {
                PrimaryButton(
                    title: LocalizedStringResource("checkIn.finished.done", defaultValue: "Done"),
                    action: close,
                )
            }
        }
        .onAppear { isTitleFocused = focusesTitle }
    }
}

/// The two suggested tools as rows of one card, each tool's badge, name and why.
private struct ToolRows: View {
    let tools: [QuickTool]
    let start: (QuickTool) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(tools.enumerated()), id: \.element) { index, tool in
                if index > 0 {
                    Divider().overlay(.theme(.borderSubtle))
                }
                Button { start(tool) } label: {
                    HStack(spacing: 12) {
                        ToolBadge(tool: tool, style: .neutral)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tool.name)
                                .font(.theme(.headline))
                                .foregroundStyle(.theme(.textPrimary))
                            Text(tool.reason)
                                .font(.theme(.caption))
                                .foregroundStyle(.theme(.textTertiary))
                        }
                        .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.forward")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.theme(.textTertiary))
                            .accessibilityHidden(true)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .frame(minHeight: 64)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .cardSurface(cornerRadius: 20)
    }
}
