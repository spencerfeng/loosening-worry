import SwiftUI

/// Breathe, full screen on the calm sage stage: the start screen, the session, then the finish screen.
struct BreatheRunView: View {
    let model: ToolRunViewModel
    let close: () -> Void

    var body: some View {
        Group {
            switch model.stage {
            case .choosing: BreatheStartView(model: model, close: close)
            case .running: BreatheSessionView(model: model)
            case .finished: BreatheFinishView(model: model, close: close)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.theme(.stage))
        .foregroundStyle(.theme(.stageInk))
    }
}

// MARK: - Start

/// Length, pace and sound, each a row showing every option with a line of help under it, then Begin. All three are
/// kept for next time.
struct BreatheStartView: View {
    let model: ToolRunViewModel
    let close: () -> Void

    var body: some View {
        StageStartView(
            tool: .breathe,
            detail: LocalizedStringResource(
                "tool.breathe.start.detail",
                defaultValue: "Slow, longer breaths out tell your body it’s safe. Works with your eyes closed.",
            ),
            close: close,
            begin: { model.begin(now: .now) },
            art: { BreatheArt(size: nil) },
            choices: { choices },
        )
    }

    @ViewBuilder private var choices: some View {
        StageChoiceRow(
            label: LocalizedStringResource("tool.length", defaultValue: "Length"),
            options: BreathePlan.minuteOptions,
            chosen: model.breatheMinutes,
            note: LocalizedStringResource("tool.breathe.breaths", defaultValue: "\(model.breathCount) breaths"),
            name: { LocalizedStringResource("tool.length.minutes", defaultValue: "\($0) min") },
            choose: { model.chooseBreatheMinutes($0) },
        )
        StageChoiceRow(
            label: LocalizedStringResource("tool.breathe.paceLabel", defaultValue: "Pace"),
            options: BreathPace.allCases,
            chosen: model.breathePace,
            note: model.breathePace.note,
            name: { $0.name },
            choose: { model.chooseBreathePace($0) },
        )
        StageSoundRow(
            isSilent: model.isSilent,
            voiceNote: LocalizedStringResource(
                "tool.breathe.sound.voice.note",
                defaultValue: "A voice guides the first breaths, then a soft ocean",
            ),
            silentNote: LocalizedStringResource(
                "tool.breathe.sound.silent.note",
                defaultValue: "No sound. One tap to breathe in, two to breathe out",
            ),
        ) { model.chooseSilent($0) }
    }
}

extension BreathPace {
    /// "Steady 4·6" or "Gentle 3·5"
    var name: LocalizedStringResource {
        switch self {
        case .steady46: LocalizedStringResource("tool.breathe.pace.steady", defaultValue: "Steady 4·6")
        case .gentle35: LocalizedStringResource("tool.breathe.pace.gentle", defaultValue: "Gentle 3·5")
        }
    }

    /// The start screen's help under the pace.
    var note: LocalizedStringResource {
        switch self {
        case .steady46:
            LocalizedStringResource("tool.breathe.pace.steady.note", defaultValue: "In for 4, pause, out for 6, pause")
        case .gentle35:
            LocalizedStringResource(
                "tool.breathe.pace.gentle.note",
                defaultValue: "In for 3, pause, out for 5, pause. Easier if 4·6 feels long",
            )
        }
    }

    /// "In 4 · pause · out 6 · pause", under the circle.
    var line: LocalizedStringResource {
        let inhale = Int(inhale / .seconds(1))
        let exhale = Int(exhale / .seconds(1))
        return LocalizedStringResource(
            "tool.breathe.pace.lineWithRests",
            defaultValue: "In \(inhale) · pause · out \(exhale) · pause",
        )
    }
}

/// The breathing circle: a pale halo and the green core, as full as `size`, from 0 to 1. With no size it breathes
/// slowly by itself, as on the start screen. Under Reduce Motion it doesn't scale: the core fades between two shades
/// instead. Decoration, so VoiceOver skips it.
struct BreatheArt: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How full, or `nil` to breathe by itself.
    let size: Double?
    var word: LocalizedStringResource?

    var body: some View {
        TimelineView(.animation(paused: size != nil || reduceMotion)) { context in
            let full = size ?? Self.idle(at: context.date)
            GeometryReader { proxy in
                let side = min(proxy.size.width, proxy.size.height)
                ZStack {
                    Circle().fill(.theme(.stageIlloOuter))
                        .opacity(0.45 + 0.35 * full)
                        .scaleEffect(reduceMotion ? 1 : 0.66 + 0.4 * full)
                    Circle().fill(.theme(.stageIlloInner))
                        .opacity(reduceMotion ? 0.55 + 0.45 * full : 1)
                        .frame(width: side * 0.74, height: side * 0.74)
                        .scaleEffect(reduceMotion ? 1 : 0.62 + 0.38 * full)
                    if let word {
                        Text(word)
                            .font(.theme(.title2))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .padding(.horizontal, side * 0.12)
                            .contentTransition(.opacity)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// One slow Steady breath, its rests included, for the start screen.
    private static func idle(at date: Date) -> Double {
        let cycle = BreathPace.steady46.cycle / .seconds(1)
        let time = Duration.seconds(date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle))
        return BreathPattern.size(of: BreathPattern.breath(at: time, pace: .steady46, of: 1))
    }
}

#if DEBUG
    #Preview("Start") {
        BreatheRunView(model: .preview(.breathe)) {}
    }

    #Preview("Session") {
        let model = ToolRunViewModel.preview(.breathe)
        model.begin(now: .now)
        return BreatheRunView(model: model) {}
    }
#endif
