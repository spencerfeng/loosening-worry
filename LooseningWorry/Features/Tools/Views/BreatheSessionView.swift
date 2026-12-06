import SwiftUI

/// The breathing: the header with the length, voice or silent and End; the breaths so far and the time left; the
/// circle with "Breathe in", "Breathe out" or, in each rest, "Pause" in it, the voice's words under it while it
/// speaks, and the pace; then Pause.
struct BreatheSessionView: View {
    let model: ToolRunViewModel

    var body: some View {
        if let breather = model.breather {
            TimelineView(.animation(paused: model.isPaused)) { context in
                let breath = breather.breath(at: context.date)
                VStack(spacing: 0) {
                    header(breather: breather, breath: breath, now: context.date)
                    Spacer(minLength: 16)
                    VStack(spacing: 32) {
                        BreatheArt(
                            size: breath.map(BreathPattern.size(of:)) ?? 0,
                            word: breath.map { Self.word(for: $0.phase) },
                        )
                        .frame(maxWidth: 270, maxHeight: 270)
                        .animation(.easeInOut(duration: 0.4), value: breath?.phase)
                        caption(breather: breather, now: context.date)
                    }
                    .padding(.horizontal, 28)
                    Spacer(minLength: 16)
                    playButton
                }
                // The first two turns are read out, then VoiceOver stays quiet under the sound. Silent has no intro, so
                // its first breath is there as the screen opens, and is read out then.
                .onChange(of: breath?.phase, initial: true) { _, phase in
                    // Nothing is said in a rest.
                    if
                        let phase, !phase.isRest, let breath, breath.number <= BreathePlan.voicedBreaths,
                        !model.isPaused
                    {
                        AccessibilityNotification.Announcement(String(localized: Self.word(for: phase))).post()
                    }
                }
            }
            // Keeps the session moving while it plays, with the screen locked too; often, so each turn's cue is on
            // time.
            .ticking(model, every: .milliseconds(50))
        }
    }

    private func header(breather: BreathePlayer, breath: Breath?, now: Date) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(LocalizedStringResource(
                        "tool.breathe.header",
                        defaultValue: "Quick tool · \(breather.plan.minutes) min",
                    ))
                    .font(.theme(.footnote))
                    .foregroundStyle(.theme(.stageInkSecondary))
                    Text(QuickTool.breathe.name)
                        .font(.theme(.headline))
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer()
                soundButton
                StageRoundButton(
                    systemImage: "xmark",
                    label: LocalizedStringResource("tool.guided.end", defaultValue: "End session"),
                ) {
                    model.end(now: .now)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                BreatheProgress(plan: breather.plan, breath: breath, fraction: breather.progress(at: now))
                    .accessibilityHidden(true)
                Text(status(breather: breather, breath: breath, now: now))
                    .font(.theme(.footnote))
                    .monospacedDigit()
                    .foregroundStyle(.theme(.stageInkSecondary))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    /// "Voice" or "Silent", changeable at any time.
    private var soundButton: some View {
        Button {
            model.chooseSilent(!model.isSilent)
        } label: {
            Label {
                Text(model.isSilent
                    ? LocalizedStringResource("tool.guided.sound.silent", defaultValue: "Silent")
                    : LocalizedStringResource("tool.breathe.sound.voice", defaultValue: "Voice"))
            } icon: {
                Image(systemName: model.isSilent ? "speaker.slash" : "speaker.wave.2")
            }
            .font(.theme(.subheadline))
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(.theme(.stageSoft), in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        // As the board has it: what it is set to, then what a tap does.
        .accessibilityLabel(Text(model.isSilent
                ? LocalizedStringResource(
                    "tool.breathe.sound.silentLabel",
                    defaultValue: "Sound: Silent. Tap to change",
                )
                : LocalizedStringResource(
                    "tool.breathe.sound.voiceLabel",
                    defaultValue: "Sound: Voice. Tap to change",
                )))
    }

    private func caption(breather: BreathePlayer, now: Date) -> some View {
        VStack(spacing: 10) {
            if let caption = breather.caption(at: now) {
                Text(caption)
                    .font(.custom(Theme.FontFace.semiBold.rawValue, size: 20, relativeTo: .title3))
                    .lineSpacing(3)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
                    // The voice is already saying it.
                    .accessibilityHidden(true)
            }
            Text(breather.plan.pace.line)
                .font(.theme(.subheadline))
                .foregroundStyle(.theme(.stageInkSecondary))
            if model.isSilent {
                Label {
                    Text(LocalizedStringResource(
                        "tool.breathe.silentNote",
                        defaultValue: "Silent · one tap to breathe in, two to breathe out",
                    ))
                } icon: {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                }
                .font(.theme(.caption))
                .foregroundStyle(.theme(.stageInkSecondary))
            }
        }
        .frame(minHeight: 110, alignment: .top)
        .animation(.easeOut(duration: 0.3), value: breather.caption(at: now))
    }

    private var playButton: some View {
        Button {
            if model.isPaused {
                model.play(now: .now)
            } else {
                model.pause(now: .now)
            }
        } label: {
            Image(systemName: model.isPaused ? "play.fill" : "pause.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.theme(.textOnAccent))
                .frame(width: 80, height: 80)
                .background(.theme(.accent), in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(model.isPaused
                ? LocalizedStringResource("tool.resume", defaultValue: "Resume")
                : LocalizedStringResource("tool.pause", defaultValue: "Pause")))
        .padding(.bottom, 32)
    }

    /// "Breath 2 of 6 · 0:46 left"; during the intro, breath 1 with all the time still to come.
    private func status(breather: BreathePlayer, breath: Breath?, now: Date) -> LocalizedStringResource {
        let number = breath?.number ?? 1
        let count = breather.plan.breathCount
        let left = Duration.seconds((breather.timeLeft(at: now) / .seconds(1)).rounded(.up))
            .formatted(.time(pattern: .minuteSecond))
        return LocalizedStringResource(
            "tool.breathe.status",
            defaultValue: "Breath \(number) of \(count) · \(left) left",
        )
    }

    static func word(for phase: Breath.Phase) -> LocalizedStringResource {
        switch phase {
        case .inhale: LocalizedStringResource("tool.breathe.in", defaultValue: "Breathe in")
        case .exhale: LocalizedStringResource("tool.breathe.out", defaultValue: "Breathe out")
        case .restAfterIn, .restAfterOut: LocalizedStringResource("tool.breathe.pause", defaultValue: "Pause")
        }
    }
}

/// One segment per breath for 1 and 3 minutes; for 5 and 10, one continuous bar, as 25 to 60 segments would be too
/// thin to read.
private struct BreatheProgress: View {
    let plan: BreathePlan
    let breath: Breath?
    /// How far through the breathing, from 0 to 1, for the continuous bar.
    let fraction: Double

    var body: some View {
        if plan.minutes <= 3 {
            HStack(spacing: 4) {
                ForEach(1 ... plan.breathCount, id: \.self) { number in
                    Capsule()
                        .fill(.theme(color(for: number)))
                        .frame(height: 4)
                }
            }
        } else {
            Capsule()
                .fill(.theme(.stageSoft))
                .frame(height: 4)
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule()
                            .fill(.theme(.stageInk))
                            .frame(width: proxy.size.width * fraction)
                    }
                }
        }
    }

    private func color(for number: Int) -> Theme.ColorRole {
        guard let breath else { return .stageSoft }
        // The last breath is done only once its rest is over.
        let isDone = number < breath.number
            || (number == breath.number && breath.progress == 1 && breath.phase == .restAfterOut)
        if isDone {
            return .stageInk
        }
        return number == breath.number ? .stageInkSecondary : .stageSoft
    }
}
