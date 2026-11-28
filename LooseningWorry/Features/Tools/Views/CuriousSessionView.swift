import SwiftUI

/// The steps in order: the header with the length, voice or silent and End; a bar of one segment per step and the
/// time left; the line as its caption, with its own time; then previous, pause and next.
struct CuriousSessionView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let model: ToolRunViewModel

    var body: some View {
        if let player = model.player {
            TimelineView(.animation(minimumInterval: 0.1, paused: model.isPaused)) { context in
                VStack(spacing: 0) {
                    header(player: player, now: context.date)
                    Spacer(minLength: 16)
                    VStack(spacing: 28) {
                        CuriousArt(isMoving: !model.isPaused)
                            .frame(maxWidth: 170, maxHeight: 170)
                        caption(player: player, now: context.date)
                    }
                    .padding(.horizontal, 28)
                    Spacer(minLength: 16)
                    controls(player: player, now: context.date)
                }
            }
            // Keeps the session moving while it plays, with the screen locked too.
            .task(id: model.isPaused) {
                while !model.isPaused, model.stage == .running {
                    model.tick(now: .now)
                    do {
                        try await Task.sleep(for: .milliseconds(200))
                    } catch {
                        return
                    }
                }
            }
            // A new line is read out by VoiceOver, since it changes without the person doing anything.
            .onChange(of: player.index) {
                AccessibilityNotification.Announcement(String(localized: player.step.caption)).post()
            }
            .sensoryFeedback(.selection, trigger: model.isSilent)
        }
    }

    private func header(player: CuriousPlayer, now: Date) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(lengthLabel)
                        .font(.theme(.footnote))
                        .foregroundStyle(.theme(.stageInkSecondary))
                    Text(QuickTool.curious.name)
                        .font(.theme(.headline))
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer()
                CuriousRoundButton(
                    systemImage: model.isSilent ? "speaker.slash" : "speaker.wave.2",
                    label: model.isSilent
                        ? LocalizedStringResource("tool.curious.voiceOn", defaultValue: "Silent mode on. Turn voice on")
                        : LocalizedStringResource("tool.curious.silentOn", defaultValue: "Voice on. Switch to silent"),
                ) {
                    model.chooseSilent(!model.isSilent)
                }
                CuriousRoundButton(
                    systemImage: "xmark",
                    label: LocalizedStringResource("tool.curious.end", defaultValue: "End session"),
                ) {
                    model.end(now: .now)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 4) {
                    ForEach(Array(player.segments.enumerated()), id: \.offset) { _, segment in
                        Capsule()
                            .fill(.theme(segment.color))
                            .frame(height: 4)
                    }
                }
                .accessibilityHidden(true)
                Text(LocalizedStringResource(
                    "tool.curious.timeLeft",
                    defaultValue: "\(Self.clock(player.timeLeft(at: now))) left",
                ))
                .font(.theme(.footnote))
                .monospacedDigit()
                .foregroundStyle(.theme(.stageInkSecondary))
                .accessibilityLabel(Text(stepSpoken(player: player, now: now)))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private func caption(player: CuriousPlayer, now: Date) -> some View {
        VStack(spacing: 14) {
            Text(player.step.caption)
                .font(.custom(Theme.FontFace.semiBold.rawValue, size: 26, relativeTo: .title))
                .lineSpacing(4)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .id(player.index)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 8)))
            Text(Self.clock(player.stepTimeLeft(at: now)))
                .font(.theme(.subheadline))
                .monospacedDigit()
                .foregroundStyle(.theme(.stageInkSecondary))
                .accessibilityHidden(true)
            if model.isSilent {
                Label {
                    Text(LocalizedStringResource(
                        "tool.curious.silentNote",
                        defaultValue: "Silent · your phone vibrates at each new step",
                    ))
                } icon: {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                }
                .font(.theme(.caption))
                .foregroundStyle(.theme(.stageInkSecondary))
            }
        }
        .frame(minHeight: 150, alignment: .top)
        .animation(.easeOut(duration: 0.4), value: player.index)
    }

    private func controls(player: CuriousPlayer, now: Date) -> some View {
        HStack(spacing: 28) {
            CuriousRoundButton(
                systemImage: "backward.end.fill",
                label: LocalizedStringResource("tool.curious.previous", defaultValue: "Previous step"),
                size: 52,
            ) {
                model.previous(now: .now)
            }
            Button {
                if model.isPaused {
                    model.play(now: .now)
                } else {
                    model.pause(now: .now)
                }
            } label: {
                ZStack {
                    Circle()
                        .stroke(.theme(.stageSoft), lineWidth: 3)
                        .frame(width: 88, height: 88)
                    Circle()
                        .trim(from: 0, to: player.stepProgress(at: now))
                        .stroke(.theme(.stageInk), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 88, height: 88)
                    Image(systemName: model.isPaused ? "play.fill" : "pause.fill")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(.theme(.textOnAccent))
                        .frame(width: 80, height: 80)
                        .background(.theme(.accent), in: .circle)
                }
                .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(model.isPaused
                    ? LocalizedStringResource("tool.resume", defaultValue: "Resume")
                    : LocalizedStringResource("tool.pause", defaultValue: "Pause")))
            if player.isLastStep {
                CuriousRoundButton(
                    systemImage: "checkmark",
                    label: LocalizedStringResource("tool.curious.finish", defaultValue: "Finish"),
                    size: 52,
                ) {
                    model.next(now: .now)
                }
            } else {
                CuriousRoundButton(
                    systemImage: "forward.end.fill",
                    label: LocalizedStringResource("tool.curious.next", defaultValue: "Next step"),
                    size: 52,
                ) {
                    model.next(now: .now)
                }
            }
        }
        .padding(.bottom, 24)
    }

    /// "Step 2 of 5, 1 minute, 12 seconds left"
    private func stepSpoken(player: CuriousPlayer, now: Date) -> LocalizedStringResource {
        let step = player.index + 1
        let count = player.steps.count
        let left = Self.spoken(player.timeLeft(at: now))
        return LocalizedStringResource("tool.curious.stepOf", defaultValue: "Step \(step) of \(count), \(left) left")
    }

    /// "Quick tool · Short · 90 sec"
    private var lengthLabel: LocalizedStringResource {
        let name = String(localized: model.curiousLength.name)
        let time = String(localized: model.curiousLength.duration)
        return LocalizedStringResource("tool.curious.header", defaultValue: "Quick tool · \(name) · \(time)")
    }

    /// "1:12", rounded up, so the last second reads 0:01 rather than 0:00.
    private static func clock(_ time: Duration) -> String {
        Duration.seconds((time / .seconds(1)).rounded(.up)).formatted(.time(pattern: .minuteSecond))
    }

    /// "1 minute, 12 seconds"
    private static func spoken(_ time: Duration) -> String {
        Duration.seconds((time / .seconds(1)).rounded(.up))
            .formatted(.units(allowed: [.minutes, .seconds], width: .wide))
    }
}

private extension CuriousPlayer.Segment {
    var color: Theme.ColorRole {
        switch self {
        case .done: .stageInk
        case .current: .stageInkSecondary
        case .ahead: .stageSoft
        }
    }
}
