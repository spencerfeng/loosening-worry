import os
import SwiftData
import SwiftUI

/// Everything parked: how the worries turned out, the next steps, what's waiting and what turned out. Any row can be
/// swiped away.
struct ParkedWorriesView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ParkedWorry.createdAt) private var all: [ParkedWorry]
    /// A waiting worry opened early, to answer now.
    @State private var checkingBack: ParkedWorry?

    var body: some View {
        let worries = ParkedWorries(all)
        NavigationStack {
            List {
                Section {
                    SummaryCard(summary: worries.summary)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                } header: {
                    Text(LocalizedStringResource(
                        "park.list.lead",
                        defaultValue: "What you set down, and how it turned out.",
                    ))
                    .font(.theme(.callout))
                    .fontWeight(.regular)
                    .foregroundStyle(.theme(.textTertiary))
                    .textCase(nil)
                    .padding(.bottom, 8)
                }
                if !worries.nextSteps.isEmpty {
                    Section(LocalizedStringResource("park.list.steps", defaultValue: "Next steps")) {
                        ForEach(worries.nextSteps) { worry in
                            StepRow(worry: worry) { toggle(worry) }
                                .swipeActions { deleteButton(worry) }
                        }
                    }
                }
                if !worries.waiting.isEmpty {
                    Section(LocalizedStringResource("park.list.waiting", defaultValue: "Waiting")) {
                        ForEach(worries.waiting) { worry in
                            WaitingRow(worry: worry) { checkingBack = worry }
                                .swipeActions { deleteButton(worry) }
                        }
                    }
                }
                if !worries.turnedOut.isEmpty {
                    Section(LocalizedStringResource("park.list.turnedOut", defaultValue: "Turned out")) {
                        ForEach(worries.turnedOut) { worry in
                            TurnedOutRow(worry: worry)
                                .swipeActions { deleteButton(worry) }
                        }
                    }
                }
                Section {} footer: {
                    Text(LocalizedStringResource("park.list.private", defaultValue: "Only you can see these."))
                        .frame(maxWidth: .infinity)
                }
            }
            .scrollContentBackground(.hidden)
            .background(.theme(.background))
            .navigationTitle(Text(LocalizedStringResource("park.list.title", defaultValue: "Parked worries")))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .sheet(item: $checkingBack) { worry in
            CheckBackView(due: [worry], all: all)
        }
    }

    private func deleteButton(_ worry: ParkedWorry) -> some View {
        Button(role: .destructive) {
            modelContext.delete(worry)
            do {
                try modelContext.save()
            } catch {
                // Kept, rather than gone from the list but not from the store.
                modelContext.rollback()
                Self.logger.error("Couldn't delete a parked worry: \(error)")
            }
        } label: {
            Label {
                Text(LocalizedStringResource("park.list.delete", defaultValue: "Delete"))
            } icon: {
                Image(systemName: "trash")
            }
        }
    }

    private func toggle(_ worry: ParkedWorry) {
        do {
            try worry.toggleStep(now: .now, save: modelContext.save)
        } catch {
            Self.logger.error("Couldn't save a step's tick: \(error)")
        }
    }

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "LooseningWorry", category: "Park")
}

/// "7 of 10 turned out fine", a bar of the three answers and its legend; a line until there are three answers.
private struct SummaryCard: View {
    let summary: ParkedWorries.Summary?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(LocalizedStringResource("park.summary.title", defaultValue: "How your worries turned out"))
                .font(.theme(.callout))
                .foregroundStyle(.theme(.textSecondary))
            if let summary {
                Text(LocalizedStringResource(
                    "park.summary.fine",
                    defaultValue: "**\(summary.fine) of \(summary.total)** turned out fine",
                ))
                .font(.theme(.title3))
                .fontWeight(.regular)
                .foregroundStyle(.theme(.textPrimary))
                OutcomeBar(summary: summary)
                FlowLayout(spacing: 14) {
                    LegendItem(outcome: .turnedOutFine, count: summary.fine)
                    LegendItem(outcome: .hardButCoped, count: summary.coped)
                    LegendItem(outcome: .asBadAsFeared, count: summary.asBadAsFeared)
                }
                Text(LocalizedStringResource("park.summary.note", defaultValue: "Your own answers, not a study."))
                    .font(.theme(.caption))
                    .foregroundStyle(.theme(.textTertiary))
            } else {
                Text(LocalizedStringResource(
                    "park.summary.empty",
                    defaultValue: "Your numbers will show here after a few check-backs.",
                ))
                .font(.theme(.body))
                .foregroundStyle(.theme(.textSecondary))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(cornerRadius: 20)
    }
}

/// The three answers' shares, side by side.
private struct OutcomeBar: View {
    let summary: ParkedWorries.Summary

    var body: some View {
        GeometryReader { proxy in
            let parts: [(ParkOutcome, Int)] = [
                (.turnedOutFine, summary.fine), (.hardButCoped, summary.coped), (.asBadAsFeared, summary.asBadAsFeared),
            ].filter { $0.1 > 0 }
            let gaps = CGFloat(max(parts.count - 1, 0)) * 2
            HStack(spacing: 2) {
                ForEach(parts, id: \.0) { outcome, count in
                    Rectangle()
                        .fill(.theme(outcome.look.fill))
                        .frame(width: (proxy.size.width - gaps) * CGFloat(count) / CGFloat(summary.total))
                }
            }
        }
        .frame(height: 12)
        .clipShape(.capsule)
        .accessibilityHidden(true)
    }
}

private struct LegendItem: View {
    let outcome: ParkOutcome
    let count: Int

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(.theme(outcome.look.fill))
                .frame(width: 10, height: 10)
                .accessibilityHidden(true)
            Text(LocalizedStringResource("park.summary.legend", defaultValue: "\(outcome.look.short) · \(count)"))
                .font(.theme(.caption))
                .foregroundStyle(.theme(.textSecondary))
        }
    }
}

/// A step to tick off, with the worry it came from.
private struct StepRow: View {
    let worry: ParkedWorry
    let toggle: () -> Void

    var body: some View {
        let isDone = worry.stepDoneAt != nil
        Button(action: toggle) {
            HStack(spacing: 12) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isDone ? .theme(.greenStrong) : .theme(.textTertiary))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: worry.stepText ?? "")
                        .font(.theme(.body))
                        .fontWeight(.semibold)
                        .strikethrough(isDone)
                        .foregroundStyle(isDone ? .theme(.textTertiary) : .theme(.textPrimary))
                    Text(LocalizedStringResource("park.list.for", defaultValue: "For “\(worry.text)”"))
                        .font(.theme(.caption))
                        .foregroundStyle(.theme(.textTertiary))
                }
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isDone ? .isSelected : [])
    }
}

/// A worry not answered yet, with its check-back day; opens the check-back early.
private struct WaitingRow: View {
    let worry: ParkedWorry
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: worry.text)
                        .font(.theme(.body))
                        .fontWeight(.semibold)
                        .foregroundStyle(.theme(.textPrimary))
                    Text(ParkedWorries.checkBackLine(for: worry, now: .now, calendar: .current))
                        .font(.theme(.caption))
                        .foregroundStyle(.theme(.textTertiary))
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.theme(.textTertiary))
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// An answered worry, with its answer as a pill.
private struct TurnedOutRow: View {
    let worry: ParkedWorry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: worry.text)
                .font(.theme(.body))
                .fontWeight(.semibold)
                .foregroundStyle(.theme(.textPrimary))
            if let outcome = worry.outcome {
                Text(outcome.look.short)
                    .font(.theme(.caption))
                    .fontWeight(.bold)
                    .foregroundStyle(.theme(outcome.look.ink))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(.theme(outcome.look.tint), in: .capsule)
            }
        }
        .padding(.vertical, 4)
    }
}

#if DEBUG
    #Preview {
        ParkedWorriesView()
            .modelContainer(AppModelContainer.preview)
    }
#endif
