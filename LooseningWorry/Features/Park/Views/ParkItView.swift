import SwiftData
import SwiftUI

/// Park a worry: the worry in one sentence, then one small step or a day to check back, then done.
struct ParkItView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model: ParkItViewModel
    @State private var runningTool: QuickTool?
    /// Asks for notifications once a worry is parked.
    let scheduler: any ReminderScheduler
    /// The done screen's Done: back to Home, wherever Park it was opened from.
    let done: () -> Void
    /// Opens the Parked worries screen, from the done screen.
    let seeParkedWorries: () -> Void

    init(
        loop: Loop? = nil,
        scheduler: any ReminderScheduler,
        done: @escaping () -> Void,
        seeParkedWorries: @escaping () -> Void,
    ) {
        _model = State(initialValue: ParkItViewModel(loop: loop))
        self.scheduler = scheduler
        self.done = done
        self.seeParkedWorries = seeParkedWorries
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                switch model.step {
                case .worry: WorryStep(model: model)
                case .choice: ChoiceStep(model: model, animation: animation)
                case .step: SmallStep(model: model)
                case .park: ParkStep(model: model)
                case .done: DoneStep(model: model) { runningTool = .breathe }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 16)
            .id(model.step)
            .transition(.opacity.combined(with: .offset(x: reduceMotion ? 0 : 24)))
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .top, spacing: 0) { header }
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
        .background(.theme(.background))
        .fullScreenCover(item: $runningTool) { tool in
            ToolRunView(tool: tool, sessions: SessionStore(context: modelContext))
        }
    }

    private var header: some View {
        VStack(spacing: 14) {
            ZStack {
                Text(LocalizedStringResource("park.title", defaultValue: "Park a worry"))
                    .font(.theme(.headline))
                    .foregroundStyle(.theme(.textPrimary))
                    .accessibilityAddTraits(.isHeader)
                HStack {
                    Button(role: .close) { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.theme(.textPrimary))
                            .frame(width: 44, height: 44)
                            .background(.theme(.surface), in: .circle)
                            .overlay { Circle().strokeBorder(.theme(.border)) }
                            .contentShape(.circle)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(LocalizedStringResource("park.close", defaultValue: "Close")))
                    Spacer()
                }
            }
            if model.step != .done {
                StepProgressBar(steps: progress)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .background(.theme(.background))
    }

    /// Three steps: the worry, the choice, then the step or the day.
    private var progress: [StepProgress] {
        let current = switch model.step {
        case .worry: 0
        case .choice: 1
        default: 2
        }
        return (0 ..< 3).map { $0 < current ? .answered : $0 == current ? .current : .upcoming }
    }

    @ViewBuilder private var bottomBar: some View {
        switch model.step {
        case .worry:
            PrimaryActionBar(
                title: LocalizedStringResource("park.next", defaultValue: "Next"),
                failure: nil,
                isEnabled: model.canContinue,
                style: .standard,
            ) { withAnimation(animation) { model.next() } }
        case .step, .park:
            PrimaryActionBar(
                title: model.step == .step
                    ? LocalizedStringResource("park.saveStep", defaultValue: "Save step")
                    : LocalizedStringResource("park.parkIt", defaultValue: "Park it"),
                failure: model.saveFailed
                    ? LocalizedStringResource("park.save.failed", defaultValue: "Couldn't save this. Please try again.")
                    : nil,
                isEnabled: model.canSave,
                style: .standard,
                action: save,
            )
        case .done:
            VStack(spacing: 4) {
                PrimaryButton(title: LocalizedStringResource("park.done", defaultValue: "Done"), action: done)
                Button(action: seeParkedWorries) {
                    Text(LocalizedStringResource("park.seeParked", defaultValue: "See parked worries"))
                        .font(.theme(.callout))
                        .foregroundStyle(.theme(.accentText))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(.theme(.background))
        case .choice:
            EmptyView()
        }
    }

    private func save() {
        withAnimation(animation) {
            model.save(now: .now, calendar: .current) { worry in
                modelContext.insert(worry)
                do {
                    try modelContext.save()
                } catch {
                    modelContext.delete(worry)
                    throw error
                }
            }
        }
        guard model.step == .done else { return }
        Task { await model.checkNotifications(with: scheduler) }
    }

    private var animation: Animation? {
        reduceMotion ? nil : .easeOut(duration: 0.28)
    }
}

/// A step's question and the line under it.
private struct StepHeading: View {
    let title: LocalizedStringResource
    var hint: LocalizedStringResource?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.theme(.title))
                .foregroundStyle(.theme(.textPrimary))
                .accessibilityAddTraits(.isHeader)
            if let hint {
                Text(hint)
                    .font(.theme(.body))
                    .foregroundStyle(.theme(.textSecondary))
            }
        }
    }
}

/// The worry, in one sentence; from Nice catch, under the loop it came from.
private struct WorryStep: View {
    @Bindable var model: ParkItViewModel
    @FocusState private var isFocused: Bool

    var body: some View {
        if let loop = model.loop {
            LoopChips(labels: [loop.triggerLabel, loop.behaviorLabel])
        }
        StepHeading(
            title: LocalizedStringResource("park.worry.question", defaultValue: "What's the worry?"),
            hint: LocalizedStringResource(
                "park.worry.hint",
                defaultValue: "The thought itself, in one sentence. We'll ask later how it turned out.",
            ),
        )
        TextField(
            text: $model.worry,
            prompt: Text(LocalizedStringResource(
                "park.worry.placeholder",
                defaultValue: "e.g. I'll be exhausted for tomorrow's presentation",
            )),
            axis: .vertical,
        ) {
            Text(LocalizedStringResource("park.worry.label", defaultValue: "The worry"))
        }
        .lineLimit(3 ... 6)
        .font(.theme(.body))
        .padding(14)
        .background(.theme(.surface), in: .rect(cornerRadius: 18))
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(.theme(.accent), lineWidth: 2) }
        .focused($isFocused)
        .onAppear { isFocused = true }
    }
}

/// The worry played back, then: can something be done about it soon?
private struct ChoiceStep: View {
    let model: ParkItViewModel
    let animation: Animation?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(LocalizedStringResource("park.choice.mind", defaultValue: "Your mind is saying"))
                .font(.theme(.subheadline))
                .fontWeight(.regular)
                .foregroundStyle(.theme(.textTertiary))
            Text(verbatim: "“\(model.writtenWorry)”")
                .font(.theme(.title3))
                .foregroundStyle(.theme(.textPrimary))
            Text(LocalizedStringResource(
                "park.choice.fact",
                defaultValue: "That's a thought, not a fact. Let's see how it turns out.",
            ))
            .font(.theme(.callout))
            .fontWeight(.regular)
            .foregroundStyle(.theme(.textSecondary))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(cornerRadius: 18)
        StepHeading(title: LocalizedStringResource(
            "park.choice.question",
            defaultValue: "Is there something you can do about it soon?",
        ))
        VStack(spacing: 10) {
            ChoiceButton(
                symbol: "arrow.right",
                tint: .greenTint,
                ink: .greenStrong,
                title: LocalizedStringResource("park.choice.step", defaultValue: "Yes, one small thing"),
                detail: LocalizedStringResource("park.choice.step.detail", defaultValue: "Turn the worry into a step"),
            ) { withAnimation(animation) { model.chooseStep() } }
            ChoiceButton(
                symbol: "bookmark",
                tint: .accentTint,
                ink: .accentText,
                title: LocalizedStringResource("park.choice.park", defaultValue: "Not really, not right now"),
                detail: LocalizedStringResource(
                    "park.choice.park.detail",
                    defaultValue: "Park it and check back later",
                ),
            ) { withAnimation(animation) { model.choosePark() } }
        }
    }
}

private struct ChoiceButton: View {
    let symbol: String
    let tint: Theme.ColorRole
    let ink: Theme.ColorRole
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.theme(ink))
                    .frame(width: 40, height: 40)
                    .background(.theme(tint), in: .rect(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.theme(.headline))
                        .foregroundStyle(.theme(.textPrimary))
                    Text(detail)
                        .font(.theme(.caption))
                        .foregroundStyle(.theme(.textTertiary))
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(minHeight: 68)
            .cardSurface(cornerRadius: 18)
            .contentShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }
}

/// One small step, ten minutes or less, with no reminder.
private struct SmallStep: View {
    @Bindable var model: ParkItViewModel
    @FocusState private var isFocused: Bool

    var body: some View {
        StepHeading(
            title: LocalizedStringResource("park.step.question", defaultValue: "What's one small step?"),
            hint: LocalizedStringResource(
                "park.step.hint",
                defaultValue: "Something you could do in ten minutes or less.",
            ),
        )
        TextField(
            text: $model.stepText,
            prompt: Text(LocalizedStringResource(
                "park.step.placeholder",
                defaultValue: "e.g. Run through the first two slides at lunch",
            )),
            axis: .vertical,
        ) {
            Text(LocalizedStringResource("park.step.label", defaultValue: "The step"))
        }
        .lineLimit(1 ... 4)
        .font(.theme(.body))
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(.theme(.surface), in: .rect(cornerRadius: 18))
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(.theme(.accent), lineWidth: 2) }
        .focused($isFocused)
        .onAppear { isFocused = true }
        Note(LocalizedStringResource(
            "park.step.note",
            defaultValue: "It goes in your next steps, with no reminder. In 3 days we'll ask how the worry turned out.",
        ))
    }
}

/// Let it wait: a day to check back.
private struct ParkStep: View {
    @Bindable var model: ParkItViewModel

    var body: some View {
        StepHeading(
            title: LocalizedStringResource("park.park.title", defaultValue: "Let it wait."),
            hint: LocalizedStringResource(
                "park.park.hint",
                defaultValue: "You don't have to solve this now. We'll check back and ask how it turned out.",
            ),
        )
        VStack(alignment: .leading, spacing: Theme.Spacing.heading) {
            SectionLabel(LocalizedStringResource("park.park.checkBack", defaultValue: "Check back"))
            WaitChips(selection: $model.wait)
        }
        Note(Text(LocalizedStringResource(
            "park.park.note",
            defaultValue: "If it comes back before then, you can tell yourself: **it's parked.**",
        )))
    }
}

/// Tomorrow, In 3 days, In a week: one to pick.
struct WaitChips: View {
    @Binding var selection: ParkWait

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(ParkWait.allCases, id: \.self) { wait in
                SelectableChip(wait.label, isSelected: selection == wait) { selection = wait }
            }
        }
    }
}

extension ParkWait {
    var label: LocalizedStringResource {
        switch self {
        case .tomorrow: LocalizedStringResource("park.wait.tomorrow", defaultValue: "Tomorrow")
        case .inThreeDays: LocalizedStringResource("park.wait.threeDays", defaultValue: "In 3 days")
        case .inAWeek: LocalizedStringResource("park.wait.week", defaultValue: "In a week")
        }
    }
}

/// A soft tinted note under a step.
private struct Note: View {
    let text: Text

    init(_ text: LocalizedStringResource) {
        self.text = Text(text)
    }

    init(_ text: Text) {
        self.text = text
    }

    var body: some View {
        text
            .font(.theme(.callout))
            .fontWeight(.regular)
            .foregroundStyle(.theme(.textSecondary))
            .lineSpacing(3)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.theme(.accentWash), in: .rect(cornerRadius: 18))
    }
}

/// Parked, or step saved: when it will be asked about, and a minute's breathing if it's still loud.
private struct DoneStep: View {
    let model: ParkItViewModel
    let breathe: () -> Void
    @AccessibilityFocusState private var isTitleFocused: Bool

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "bookmark")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(.theme(.accentText))
                .frame(width: 72, height: 72)
                .background(.theme(.accentTint), in: .circle)
                .accessibilityHidden(true)
            if let title = model.doneTitle(now: .now, calendar: .current) {
                Text(title)
                    .font(.theme(.title))
                    .foregroundStyle(.theme(.textPrimary))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($isTitleFocused)
            }
            if let text = model.doneText(now: .now, calendar: .current) {
                Text(text)
                    .font(.theme(.body))
                    .foregroundStyle(.theme(.textSecondary))
                    .frame(maxWidth: 310)
            }
            if let note = model.notificationsNote {
                Text(note)
                    .font(.theme(.callout))
                    .fontWeight(.regular)
                    .foregroundStyle(.theme(.textSecondary))
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.top, 32)
        .onAppear { isTitleFocused = true }
        ToolCard(
            tool: .breathe,
            detail: LocalizedStringResource("park.done.breathe", defaultValue: "Still feeling it? Breathe, one minute"),
            action: breathe,
        )
        .padding(.top, 8)
    }
}

#if DEBUG
    #Preview {
        ParkItView(scheduler: NotificationReminderScheduler { nil }) {} seeParkedWorries: {}
            .modelContainer(AppModelContainer.preview)
    }
#endif
