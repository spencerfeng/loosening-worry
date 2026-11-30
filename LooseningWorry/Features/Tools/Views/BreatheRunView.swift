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
        VStack(spacing: 0) {
            HStack {
                Spacer()
                StageRoundButton(
                    systemImage: "xmark",
                    label: LocalizedStringResource("tool.close", defaultValue: "Close"),
                ) {
                    close()
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    BreatheArt(size: nil)
                        .frame(maxWidth: 150, maxHeight: 150)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(LocalizedStringResource("tool.guided.quickTool", defaultValue: "Quick tool"))
                            .font(.theme(.subheadline))
                            .foregroundStyle(.theme(.stageInkSecondary))
                        Text(QuickTool.breathe.name)
                            .font(.theme(.title))
                            .accessibilityAddTraits(.isHeader)
                        Text(LocalizedStringResource(
                            "tool.breathe.start.detail",
                            defaultValue: """
                            Slow, longer breaths out tell your body it’s safe. Works with your eyes closed.
                            """,
                        ))
                        .font(.theme(.body))
                        .foregroundStyle(.theme(.stageInkSecondary))
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    choices
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            .scrollBounceBehavior(.basedOnSize)

            Button {
                model.begin(now: .now)
            } label: {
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

    private var choices: some View {
        VStack(alignment: .leading, spacing: 14) {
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
            StageChoiceRow(
                label: LocalizedStringResource("tool.breathe.sound", defaultValue: "Sound"),
                options: [false, true],
                chosen: model.isSilent,
                note: model.isSilent
                    ? LocalizedStringResource(
                        "tool.breathe.sound.silent.note",
                        defaultValue: "No sound. One tap to breathe in, two to breathe out",
                    )
                    : LocalizedStringResource(
                        "tool.breathe.sound.voice.note",
                        defaultValue: "A voice guides the first breaths, then a soft ocean",
                    ),
                name: {
                    $0
                        ? LocalizedStringResource("tool.breathe.sound.silent", defaultValue: "Silent")
                        : LocalizedStringResource("tool.guided.start.voice", defaultValue: "With voice")
                },
                choose: { model.chooseSilent($0) },
            )
        }
    }
}

/// A small label over every option, the chosen one filled in, and a line of help under them. The options sit in a
/// row, or one under another when the text is too large for them to fit.
private struct StageChoiceRow<Option: Hashable>: View {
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
            LocalizedStringResource("tool.breathe.pace.steady.note", defaultValue: "In for 4, out for 6")
        case .gentle35:
            LocalizedStringResource(
                "tool.breathe.pace.gentle.note",
                defaultValue: "In for 3, out for 5. Easier if 4·6 feels long",
            )
        }
    }

    /// "In for 4 · out for 6", under the circle.
    var line: LocalizedStringResource {
        let inhale = Int(inhale / .seconds(1))
        let exhale = Int(exhale / .seconds(1))
        return LocalizedStringResource("tool.breathe.pace.line", defaultValue: "In for \(inhale) · out for \(exhale)")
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

    /// A slow 10 second breath, for the start screen.
    private static func idle(at date: Date) -> Double {
        let time = Duration.seconds(date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10))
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
