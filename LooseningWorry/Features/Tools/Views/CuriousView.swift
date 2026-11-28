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

/// Short or Full, voice or silent, then Begin. Both are kept for next time.
struct CuriousStartView: View {
    let model: ToolRunViewModel
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                CuriousRoundButton(
                    systemImage: "xmark",
                    label: LocalizedStringResource("tool.close", defaultValue: "Close"),
                ) {
                    close()
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            CuriousArt(isMoving: true)
                .frame(maxWidth: 230, maxHeight: 230)
                .frame(maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(LocalizedStringResource("tool.curious.quickTool", defaultValue: "Quick tool"))
                        .font(.theme(.subheadline))
                        .foregroundStyle(.theme(.stageInkSecondary))
                    Text(QuickTool.curious.name)
                        .font(.theme(.title))
                        .accessibilityAddTraits(.isHeader)
                    Text(LocalizedStringResource(
                        "tool.curious.start.detail",
                        defaultValue: """
                        Look at the feeling itself, not the story about it. Best with headphones and your eyes closed.
                        """,
                    ))
                    .font(.theme(.body))
                    .foregroundStyle(.theme(.stageInkSecondary))
                    .fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 10) {
                    ForEach(SessionLength.allCases, id: \.self) { length in
                        LengthChoice(length: length, isChosen: model.curiousLength == length) {
                            model.chooseCuriousLength(length)
                        }
                    }
                }

                Button {
                    model.chooseSilent(!model.isSilent)
                } label: {
                    Label {
                        Text(model.isSilent
                            ? LocalizedStringResource(
                                "tool.curious.start.silent",
                                defaultValue: "Silent: read along, vibrates each step",
                            )
                            : LocalizedStringResource("tool.curious.start.voice", defaultValue: "With voice"))
                    } icon: {
                        Image(systemName: model.isSilent ? "speaker.slash" : "speaker.wave.2")
                    }
                    .font(.theme(.callout))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(.theme(.stageSoft), in: .capsule)
                    .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(model.isSilent ? .isSelected : [])

                Button {
                    model.begin(now: .now)
                } label: {
                    Label {
                        Text(LocalizedStringResource("tool.curious.begin", defaultValue: "Begin"))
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
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }
}

/// "Short, 90 sec" or "Full, 3 min", one picked.
private struct LengthChoice: View {
    let length: SessionLength
    let isChosen: Bool
    let choose: () -> Void

    var body: some View {
        Button(action: choose) {
            VStack(alignment: .leading, spacing: 2) {
                Text(length.name)
                    .font(.theme(.headline))
                Text(length.duration)
                    .font(.theme(.caption))
                    .opacity(0.8)
            }
            .foregroundStyle(.theme(isChosen ? .stage : .stageInk))
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(.theme(isChosen ? .stageInk : .stageSoft), in: .rect(cornerRadius: 18))
            .contentShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

extension SessionLength {
    var name: LocalizedStringResource {
        switch self {
        case .short: LocalizedStringResource("tool.curious.length.short", defaultValue: "Short")
        case .full: LocalizedStringResource("tool.curious.length.full", defaultValue: "Full")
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

/// A round button on the stage: Close, the speaker, End, previous and next.
struct CuriousRoundButton: View {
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

/// The one quiet illustration: two soft circles and a faint closed ring, slowly breathing while the session plays.
/// Still under Reduce Motion. Decoration, so VoiceOver skips it.
struct CuriousArt: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isMoving: Bool

    var body: some View {
        TimelineView(.animation(paused: !isMoving || reduceMotion)) { context in
            let phase = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate / Self.breath * 2 * .pi
            let scale = 0.96 + 0.04 * (1 - cos(phase)) / 2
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
