import SwiftData
import SwiftUI

/// The shell every tool runs in, full screen: Close, the tool's name, End, and what its pacing needs. A counted tool
/// shows its time in the header; a paged tool shows none. On End the finish screen asks how the person feels now. A
/// guided tool runs on its own stage instead, from its start screen to its finish.
struct ToolRunView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var model: ToolRunViewModel
    /// Told, as the tool closes, the loop the run saved of its own, if any.
    private let closed: (_ savedLoop: Loop?) -> Void

    /// - Parameters:
    ///   - loop: The loop just logged, for a tool started from Nice catch; the session belongs to it.
    ///   - trigger: The trigger the person is meeting with this tool, for a run started from the logger's "Nothing
    ///     yet"; the run saves a loop of its own.
    ///   - closed: Told, as the tool closes, by Done or by Close, the loop the run saved of its own, if any: a sitting
    ///     from "Nothing yet" can save one and then go on to another tool.
    init(
        tool: QuickTool,
        sessions: any SessionRecording,
        loop: Loop? = nil,
        meeting trigger: OptionChoice? = nil,
        closed: @escaping (_ savedLoop: Loop?) -> Void = { _ in },
    ) {
        _model = State(initialValue: ToolRunViewModel(
            tool: tool,
            now: .now,
            choices: .standard,
            sound: GuidedAudio(),
            sessions: sessions,
            loop: loop,
            meeting: trigger,
        ))
        self.closed = closed
    }

    var body: some View {
        Group {
            if model.tool == .curious {
                CuriousRunView(model: model) { close() }
            } else if model.tool == .breathe {
                BreatheRunView(model: model) { close() }
            } else {
                NavigationStack {
                    Group {
                        switch model.stage {
                        case .choosing, .running: running
                        case .finished:
                            ToolFinishView(model: model) { close() }
                        }
                    }
                    .background(.theme(.background))
                    .navigationBarTitleDisplayMode(.inline)
                }
            }
        }
        // A soft tap when a guided session ends by itself; End is the person's own doing, so it needs none.
        .sensoryFeedback(.impact(weight: .light), trigger: model.stage) { _, stage in
            stage == .finished && model.finishedOnTime
        }
        // Only leaving the app pauses: a glance at Control Center or Notification Center (inactive) doesn't.
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: model.returnToApp(now: .now)
            case .background: model.leaveApp(now: .now)
            default: break
            }
        }
    }

    private func close() {
        closed(model.meetingLoop)
        dismiss()
    }

    private var running: some View {
        ToolBody(model: model)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { close() }
                }
                ToolbarItem(placement: .principal) {
                    ToolRunPill(model: model)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        model.end(now: .now)
                    } label: {
                        Text(LocalizedStringResource("tool.end", defaultValue: "End"))
                    }
                    .tint(.theme(.accentText))
                }
            }
            // Keeps the timer moving while the run is on screen and not paused.
            .ticking(model, every: .milliseconds(250))
    }
}

/// The run's header: the tool's name, with a counted tool's time beside it ("Note it · 0:42 / 1:30", just
/// "Note it · 1:52" once past its length). Until its first tap starts the time it shows only the target ("Note it ·
/// 1:30"), rather than a "0:00" that looks stuck.
/// Only a counted tool's pill reads the clock, so the others aren't redrawn as it ticks.
private struct ToolRunPill: View {
    let model: ToolRunViewModel

    var body: some View {
        ToolPill(text: text, ink: model.tool.onTint, tint: model.tool.tint)
            .accessibilityAddTraits(model.tool.pacing == .counted ? .updatesFrequently : [])
    }

    private var text: LocalizedStringResource {
        let tool = model.tool
        guard tool.pacing == .counted, let length = tool.length else { return tool.name }
        let name = String(localized: tool.name)
        let lengthText = length.formatted(.time(pattern: .minuteSecond))
        guard model.hasStarted else {
            return LocalizedStringResource("tool.run.countedTarget", defaultValue: "\(name) · \(lengthText)")
        }
        let elapsedText = model.elapsed.formatted(.time(pattern: .minuteSecond))
        return !model.isPastLength
            ? LocalizedStringResource("tool.run.counted", defaultValue: "\(name) · \(elapsedText) / \(lengthText)")
            : LocalizedStringResource("tool.run.countedPast", defaultValue: "\(name) · \(elapsedText)")
    }
}

/// A pill in the header: the run's tool in its own hue, or "Session complete" in the accent.
struct ToolPill: View {
    let text: LocalizedStringResource
    let ink: Theme.ColorRole
    let tint: Theme.ColorRole

    var body: some View {
        Text(text)
            .font(.theme(.subheadline))
            .foregroundStyle(.theme(ink))
            .padding(.vertical, 8)
            .padding(.horizontal, 14)
            .background(.theme(tint), in: .capsule)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The tool itself, which drives the run: a counted tool starts its timer on its first tap. Each tool takes its place
/// here as it's built.
private struct ToolBody: View {
    @Environment(\.modelContext) private var modelContext

    let model: ToolRunViewModel

    var body: some View {
        switch model.tool {
        case .noteIt: NoteItView(model: model)
        case .beKind: BeKindView(model: model, store: PhraseStore(context: modelContext))
        // Get curious and Breathe run on their own stage, never in this shell.
        case .curious, .breathe: EmptyView()
        }
    }
}

#if DEBUG
    #Preview {
        ToolRunView(tool: .curious, sessions: SessionStore(context: AppModelContainer.preview.mainContext))
    }
#endif
