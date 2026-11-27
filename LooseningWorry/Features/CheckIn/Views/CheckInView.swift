import SwiftData
import SwiftUI

/// A check-in on one sheet over Home: how it feels, then any words for it and the areas it's about, then Done. The same
/// sheet then says it's checked in and, after an unpleasant one, offers two tools and a way into the logger.
///
/// Each change of size goes in order: what's leaving fades, the sheet resizes, then what's new fades in, rising into
/// place. Picking a level grows the sheet for the words and areas; Done fades the questions, fits the sheet to "Checked
/// in", then shows it.
struct CheckInView: View {
    /// Where the sheet is in the move from the questions to "Checked in".
    private enum Phase {
        case asking, leaving, resizing, checkedIn
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model = CheckInViewModel()
    @State private var runningTool: QuickTool?
    @State private var phase = Phase.asking
    /// Whether the sheet has grown to make room for the words and areas.
    @State private var isExpanded = false
    /// Whether the words and areas show, once the sheet has grown.
    @State private var showsDetails = false
    /// Heights measured to size the sheet: the question and levels, the words and areas and "Checked in" (both
    /// measured out of sight, so the sheet can resize before they show), and the Done bar.
    @State private var questionHeight: CGFloat = 0
    @State private var detailsHeight: CGFloat = 0
    @State private var checkedInHeight: CGFloat = 0
    @State private var doneBarHeight: CGFloat = 0
    /// The size the sheet shows. A drag to any other size springs back, as the sheet only ever fits its content.
    @State private var selectedDetent = PresentationDetent.medium
    /// The steps of a resize under way, cancelled if the sheet closes before they finish.
    @State private var sequence: Task<Void, Never>?
    /// Closes the check-in and opens the logger, from the link under the tools.
    let logLoop: () -> Void

    var body: some View {
        ScrollView {
            Group {
                switch phase {
                case .asking, .leaving:
                    VStack(spacing: Self.gap) {
                        Question(model: model, pick: pick)
                            .onGeometryChange(for: CGFloat.self, of: \.size.height) { questionHeight = $0 }
                        if showsDetails {
                            Details(model: model, words: model.words)
                                .transition(Self.arrival)
                        }
                    }
                    .opacity(phase == .leaving ? 0 : 1)
                case .resizing:
                    Color.clear.frame(height: 0)
                case .checkedIn:
                    if let suggestion = model.suggestion {
                        checkedIn(suggestion)
                            .transition(Self.arrival)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, Self.topPadding)
            .padding(.bottom, Self.bottomPadding)
        }
        // Only scrolls when the content can't fit, as at the largest text sizes.
        .scrollBounceBehavior(.basedOnSize)
        .background(alignment: .top) { measured }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Pinned to the sheet's bottom, so it stays put while the sheet grows.
            if phase == .asking || phase == .leaving {
                PrimaryActionBar(
                    title: LocalizedStringResource("checkIn.done", defaultValue: "Done"),
                    failure: model.saveFailed ? Self.saveFailedMessage : nil,
                    isEnabled: model.canFinish,
                    style: .standard,
                    action: finish,
                )
                .opacity(phase == .leaving ? 0 : 1)
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { doneBarHeight = $0 }
            }
        }
        .overlay(alignment: .topTrailing) {
            Button(role: .close) { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.theme(.textSecondary))
                    .frame(width: 36, height: 36)
                    .background(.theme(.surfaceSunken), in: .circle)
                    .frame(width: 44, height: 44)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(LocalizedStringResource("checkIn.close", defaultValue: "Close")))
            .padding(.top, 8)
            .padding(.trailing, 12)
        }
        .background(.theme(.background))
        // Every size is offered, so moving between them animates.
        .presentationDetents(detents, selection: $selectedDetent)
        .presentationDragIndicator(.visible)
        .onChange(of: detent, initial: true) { selectedDetent = detent }
        .onChange(of: selectedDetent) {
            if selectedDetent != detent {
                withAnimation(Self.resize) { selectedDetent = detent }
            }
        }
        .onDisappear { sequence?.cancel() }
        .sensoryFeedback(.selection, trigger: model.pleasantness)
        .sensoryFeedback(.selection, trigger: model.feelings)
        .sensoryFeedback(.selection, trigger: model.areas)
        .sensoryFeedback(.success, trigger: model.suggestion != nil) { _, isDone in isDone }
        .fullScreenCover(item: $runningTool) { tool in
            ToolRunView(tool: tool, sessions: SessionStore(context: modelContext))
        }
    }

    private func checkedIn(_ suggestion: CheckInSuggestion, focusesTitle: Bool = true) -> some View {
        CheckedIn(
            model: model,
            suggestion: suggestion,
            focusesTitle: focusesTitle,
            start: { runningTool = $0 },
            logLoop: logLoop,
            close: dismiss.callAsFunction,
        )
    }

    /// What's still to show, laid out but never seen, so the sheet knows what size to take before it shows.
    private var measured: some View {
        ZStack(alignment: .top) {
            Details(model: model, words: Feeling.words(for: model.pleasantness ?? .unpleasant))
                .padding(.horizontal, 20)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { detailsHeight = $0 }
            if let suggestion = model.suggestion {
                checkedIn(suggestion, focusesTitle: false)
                    .padding(.horizontal, 20)
                    .padding(.top, Self.topPadding)
                    .padding(.bottom, Self.bottomPadding)
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self, of: \.size.height) { checkedInHeight = $0 }
            }
        }
        .hidden()
    }

    /// Picks a level. The first pick grows the sheet, then shows the words and areas in the room made.
    private func pick(_ level: Pleasantness) {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { model.choose(level) }
        guard !isExpanded else { return }
        guard !reduceMotion else {
            isExpanded = true
            showsDetails = true
            return
        }
        sequence = Task {
            withAnimation(Self.resize) {
                isExpanded = true
                selectedDetent = .height(expandedHeight)
            }
            guard await Self.pause(.milliseconds(300)) else { return }
            withAnimation(.easeOut(duration: 0.3)) { showsDetails = true }
        }
    }

    /// Done saves, then the questions fade, the sheet fits "Checked in", and it shows. A failed try is announced each
    /// time, not just the first, and the questions stay.
    private func finish() {
        // Done fades with the questions but can still be tapped while it does; one save starts one sequence.
        guard phase == .asking else { return }
        let store = CheckInStore(context: modelContext)
        model.finish { try store.add($0) }
        if model.saveFailed {
            AccessibilityNotification.Announcement(String(localized: Self.saveFailedMessage)).post()
            return
        }
        guard !reduceMotion else {
            phase = .checkedIn
            return
        }
        // Set now, not in the task, so a second tap finds the questions already leaving.
        withAnimation(.easeOut(duration: 0.15)) { phase = .leaving }
        sequence?.cancel()
        sequence = Task {
            guard await Self.pause(.milliseconds(220)) else { return }
            withAnimation(Self.resize) {
                phase = .resizing
                selectedDetent = detent
            }
            guard await Self.pause(.milliseconds(300)) else { return }
            withAnimation(.easeOut(duration: 0.3)) { phase = .checkedIn }
        }
    }

    /// Waits `duration`; `false` if the sequence was cancelled meanwhile, as when the sheet closed.
    private static func pause(_ duration: Duration) async -> Bool {
        do {
            try await Task.sleep(for: duration)
            return true
        } catch {
            return false
        }
    }

    /// The question and levels with the Done bar.
    private var compactHeight: CGFloat {
        Self.topPadding + questionHeight + Self.bottomPadding + doneBarHeight
    }

    /// Room for the words and areas too.
    private var expandedHeight: CGFloat {
        compactHeight + Self.gap + detailsHeight
    }

    private var detents: Set<PresentationDetent> {
        // The size showing is always offered, so the sheet is never asked for one it doesn't have.
        var sizes: Set<PresentationDetent> = [.height(compactHeight), .height(expandedHeight), selectedDetent]
        if checkedInHeight > 0 {
            sizes.insert(.height(checkedInHeight))
        }
        return sizes
    }

    private var detent: PresentationDetent {
        switch phase {
        case .asking, .leaving: .height(isExpanded ? expandedHeight : compactHeight)
        // Until "Checked in" is measured, the sheet keeps its size.
        case .resizing, .checkedIn: .height(checkedInHeight > 0 ? checkedInHeight : expandedHeight)
        }
    }

    /// What's new fades in, rising into place.
    private static let arrival = AnyTransition.opacity.combined(with: .offset(y: 24))
    private static let resize = Animation.smooth(duration: 0.35)
    private static let gap: CGFloat = 18
    private static let topPadding: CGFloat = 28
    private static let bottomPadding: CGFloat = 12

    fileprivate static let saveFailedMessage = LocalizedStringResource(
        "checkIn.save.failed",
        defaultValue: "Couldn't save this check-in. Please try again.",
    )
}

/// How it feels: the question over the five levels.
private struct Question: View {
    let model: CheckInViewModel
    let pick: (Pleasantness) -> Void

    var body: some View {
        VStack(spacing: 18) {
            Text(LocalizedStringResource("checkIn.question", defaultValue: "How are you feeling right now?"))
                .font(.theme(.title2))
                .foregroundStyle(.theme(.textPrimary))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .accessibilityAddTraits(.isHeader)
            LevelPicker(selection: model.pleasantness, choose: pick)
        }
    }
}

/// The words for the level picked and the areas, both optional.
private struct Details: View {
    let model: CheckInViewModel
    let words: [Feeling]

    var body: some View {
        VStack(spacing: 18) {
            ChipGroup(title: LocalizedStringResource("checkIn.words.title", defaultValue: "Any words for it?")) {
                ForEach(words, id: \.self) { feeling in
                    SelectableChip(feeling.label, isSelected: model.feelings.contains(feeling)) {
                        model.toggle(feeling)
                    }
                }
            }
            ChipGroup(title: LocalizedStringResource("checkIn.areas.title", defaultValue: "What's it about?")) {
                ForEach(CheckInArea.allCases, id: \.self) { area in
                    SelectableChip(area.label, isSelected: model.areas.contains(area)) {
                        model.toggle(area)
                    }
                }
            }
        }
    }
}

/// The five levels in a row, awful to great, one to pick.
private struct LevelPicker: View {
    let selection: Pleasantness?
    let choose: (Pleasantness) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Pleasantness.allCases, id: \.self) { level in
                let isChosen = selection == level
                Button { choose(level) } label: {
                    VStack(spacing: 6) {
                        LevelMark(level: level)
                            .scaleEffect(isChosen ? 1.15 : 1)
                            .frame(height: 28)
                        Text(level.label)
                            .font(.theme(.subheadline))
                            .fontWeight(isChosen ? .heavy : .semibold)
                            .foregroundStyle(isChosen ? .theme(.textPrimary) : .theme(.textSecondary))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: 78)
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
    }
}

/// A dot that grows toward each end: mauve below okay, gray at it, ochre above.
private struct LevelMark: View {
    let level: Pleasantness

    var body: some View {
        Circle()
            .fill(.theme(color))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    private var size: CGFloat {
        switch level {
        case .veryUnpleasant, .veryPleasant: 24
        case .unpleasant, .pleasant: 17
        case .neutral: 11
        }
    }

    private var color: Theme.ColorRole {
        switch level {
        case .veryUnpleasant: .levelAwfulFill
        case .unpleasant: .levelBadFill
        case .neutral: .levelOkayFill
        case .pleasant: .levelGoodFill
        case .veryPleasant: .levelGreatFill
        }
    }
}

/// An optional question's title over its chips, centered.
private struct ChipGroup<Chips: View>: View {
    let title: LocalizedStringResource
    @ViewBuilder let chips: Chips

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.theme(.headline))
                    .foregroundStyle(.theme(.textPrimary))
                    .accessibilityAddTraits(.isHeader)
                Text(LocalizedStringResource("checkIn.optional", defaultValue: "Optional"))
                    .font(.theme(.subheadline))
                    .fontWeight(.regular)
                    .foregroundStyle(.theme(.textTertiary))
            }
            FlowLayout(spacing: 8, alignment: .center) {
                chips
            }
        }
    }
}

#if DEBUG
    #Preview {
        Color.clear
            .sheet(isPresented: .constant(true)) {
                CheckInView {}
            }
            .modelContainer(AppModelContainer.preview)
    }
#endif
