import SwiftData
import SwiftUI

/// "How did it turn out?" for each parked worry due, oldest first. Done stops at any point.
struct CheckBackView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model: CheckBackViewModel
    @State private var runningTool: QuickTool?

    /// - Parameters:
    ///   - due: The worries to ask about, asked oldest first; one alone when opened early from the list.
    ///   - all: Every parked worry, for the count of those that turned out fine.
    init(due: [ParkedWorry], all: [ParkedWorry]) {
        _model = State(initialValue: CheckBackViewModel(due: due, all: all))
    }

    var body: some View {
        ScrollView {
            if let worry = model.current {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(parkedLine(worry))
                            .font(.theme(.subheadline))
                            .fontWeight(.regular)
                            .foregroundStyle(.theme(.textTertiary))
                        Text(verbatim: "“\(worry.text)”")
                            .font(.theme(.title3))
                            .foregroundStyle(.theme(.textPrimary))
                    }
                    Text(LocalizedStringResource("park.checkBack.question", defaultValue: "How did it turn out?"))
                        .font(.theme(.title))
                        .foregroundStyle(.theme(.textPrimary))
                        .accessibilityAddTraits(.isHeader)
                    VStack(spacing: 8) {
                        ForEach(Self.answers, id: \.label.key) { option in
                            AnswerRow(
                                label: option.label,
                                dot: option.dot,
                                isChosen: model.answer == option.answer,
                            ) { withAnimation(animation) { model.pick(option.answer) } }
                        }
                    }
                    if let reply = model.reply {
                        ReplyCard(model: model, reply: reply) { runningTool = .beKind }
                            .transition(.opacity.combined(with: .offset(y: reduceMotion ? 0 : 8)))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .id(ObjectIdentifier(worry))
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                if model.hasNext, model.answer != nil {
                    PrimaryButton(title: LocalizedStringResource("park.checkBack.next", defaultValue: "Next worry")) {
                        withAnimation(animation) {
                            model.next(now: .now, calendar: .current, save: save)
                        }
                    }
                }
                PrimaryButton(title: LocalizedStringResource("park.checkBack.done", defaultValue: "Done")) {
                    // Finishing closes the screen, below.
                    model.finish(now: .now, calendar: .current, save: save)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(.theme(.background))
        }
        .background(.theme(.background))
        // Answered on another device since the notification came: nothing left to ask.
        .onAppear {
            if model.current == nil {
                dismiss()
            }
        }
        .onChange(of: model.isFinished) { _, isFinished in
            if isFinished {
                dismiss()
            }
        }
        .fullScreenCover(item: $runningTool) { tool in
            ToolRunView(tool: tool, sessions: SessionStore(context: modelContext))
        }
    }

    private func save() throws {
        try modelContext.save()
    }

    /// "Parked 3 days ago", or "Step saved 3 days ago".
    private func parkedLine(_ worry: ParkedWorry) -> LocalizedStringResource {
        let when = worry.createdAt.formatted(.relative(presentation: .named))
        return worry.stepText == nil
            ? LocalizedStringResource("park.checkBack.parked", defaultValue: "Parked \(when)")
            : LocalizedStringResource("park.checkBack.stepped", defaultValue: "Step saved \(when)")
    }

    private struct Option {
        let answer: CheckBackAnswer
        let label: LocalizedStringResource
        let dot: Theme.ColorRole
    }

    private static let answers = ParkOutcome.allCases.map {
        Option(answer: .outcome($0), label: $0.look.answer, dot: $0.look.fill)
    } + [
        Option(
            answer: .tooSoon,
            label: LocalizedStringResource("park.answer.tooSoon", defaultValue: "Too soon to tell"),
            dot: .grayFill,
        )
    ]

    private var animation: Animation? {
        reduceMotion ? nil : .easeOut(duration: 0.26)
    }
}

private struct AnswerRow: View {
    let label: LocalizedStringResource
    let dot: Theme.ColorRole
    let isChosen: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Circle()
                    .fill(.theme(dot))
                    .frame(width: 12, height: 12)
                    .accessibilityHidden(true)
                Text(label)
                    .font(.theme(.headline))
                    .foregroundStyle(.theme(.textPrimary))
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(isChosen ? .theme(.accentWash) : .theme(.surface), in: .rect(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(isChosen ? .theme(.accent) : .theme(.borderSubtle), lineWidth: 2)
            }
            .contentShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

/// The reply to the answer, with when to ask again after "Too soon to tell", or Be kind after "As bad as I feared".
private struct ReplyCard: View {
    @Bindable var model: CheckBackViewModel
    let reply: LocalizedStringResource
    let beKind: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(reply)
                .font(.theme(.body))
                .fontWeight(.semibold)
                .foregroundStyle(.theme(.textPrimary))
            if model.answer == .tooSoon {
                WaitChips(selection: $model.again)
            }
            if model.offersBeKind {
                Button(action: beKind) {
                    Text(LocalizedStringResource("park.checkBack.beKind", defaultValue: "Try Be kind"))
                        .font(.theme(.callout))
                        .foregroundStyle(.theme(.redOnTint))
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                        .background(.theme(.redTint), in: .capsule)
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(cornerRadius: 18)
        .accessibilityElement(children: .contain)
    }
}
