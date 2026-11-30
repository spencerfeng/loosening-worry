import SwiftUI

/// Get curious, full screen on its calm sage stage: the start screen, the session, then the finish screen.
struct CuriousRunView: View {
    let model: ToolRunViewModel
    let close: () -> Void

    var body: some View {
        Group {
            switch model.stage {
            case .choosing: CuriousStartView(model: model, close: close)
            case .running: CuriousSessionView(model: model)
            case .finished: CuriousFinishView(model: model, close: close)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.theme(.stage))
        .foregroundStyle(.theme(.stageInk))
    }
}

// MARK: - Start

/// Length and sound, each a row showing every option with a line of help under it, then Begin. Both are kept for next
/// time.
struct CuriousStartView: View {
    let model: ToolRunViewModel
    let close: () -> Void

    var body: some View {
        StageStartView(
            tool: .curious,
            detail: LocalizedStringResource(
                "tool.curious.start.detail",
                defaultValue: """
                Look at the feeling itself, not the story about it. Best with headphones and your eyes closed.
                """,
            ),
            close: close,
            begin: { model.begin(now: .now) },
            art: { CuriousArt(isMoving: true) },
            choices: {
                StageChoiceRow(
                    label: LocalizedStringResource("tool.length", defaultValue: "Length"),
                    options: SessionLength.allCases,
                    chosen: model.curiousLength,
                    note: model.curiousLength.note,
                    name: { $0.name },
                    choose: { model.chooseCuriousLength($0) },
                )
                StageSoundRow(
                    isSilent: model.isSilent,
                    voiceNote: LocalizedStringResource(
                        "tool.curious.sound.voice.note",
                        defaultValue: "A voice guides each step, with captions",
                    ),
                    silentNote: LocalizedStringResource(
                        "tool.curious.sound.silent.note",
                        defaultValue: "No sound. Read along; your phone taps at each new step",
                    ),
                ) { model.chooseSilent($0) }
            },
        )
    }
}

extension SessionLength {
    var name: LocalizedStringResource {
        switch self {
        case .short: LocalizedStringResource("tool.curious.length.short", defaultValue: "Short")
        case .full: LocalizedStringResource("tool.curious.length.full", defaultValue: "Full")
        }
    }

    /// The start screen's help under the length: how many steps, and about how long.
    var note: LocalizedStringResource {
        switch self {
        case .short: LocalizedStringResource("tool.curious.length.short.note", defaultValue: "5 steps, about 90 sec")
        case .full: LocalizedStringResource("tool.curious.length.full.note", defaultValue: "9 steps, about 3 min")
        }
    }

    /// "90 sec" or "3 min"; the time each runs is about this.
    var duration: LocalizedStringResource {
        switch self {
        case .short: LocalizedStringResource("tool.curious.length.short.time", defaultValue: "90 sec")
        case .full: LocalizedStringResource("tool.curious.length.full.time", defaultValue: "3 min")
        }
    }
}

/// The one quiet illustration: two soft circles and a faint closed ring, slowly breathing while the session plays.
/// Still under Reduce Motion. Decoration, so VoiceOver skips it.
struct CuriousArt: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isMoving: Bool

    var body: some View {
        TimelineView(.animation(paused: !isMoving || reduceMotion)) { context in
            let phase = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate / Self.breath * 2 * .pi
            let scale = 0.94 + 0.06 * (1 - cos(phase)) / 2
            GeometryReader { proxy in
                let side = min(proxy.size.width, proxy.size.height)
                ZStack {
                    Circle()
                        .stroke(.theme(.stageRing).opacity(0.5), lineWidth: max(side / 66, 1.5))
                        .frame(width: side * 0.8, height: side * 0.8)
                    Circle().fill(.theme(.stageIlloOuter))
                        .frame(width: side * 0.62, height: side * 0.62)
                    Circle().fill(.theme(.stageIlloInner))
                        .frame(width: side * 0.3, height: side * 0.3)
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
                .scaleEffect(scale)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// Seconds for one slow swell and settle.
    private static let breath = 8.0
}

#if DEBUG
    #Preview("Start") {
        CuriousRunView(model: .preview(.curious)) {}
    }

    #Preview("Session") {
        let model = ToolRunViewModel.preview(.curious)
        model.begin(now: .now)
        return CuriousRunView(model: model) {}
    }
#endif
