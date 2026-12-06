import Foundation

/// Breathe's pace: Steady, in for 4 and out for 6, or Gentle, in for 3 and out for 5, for anyone 4·6 feels long to. A
/// second's rest follows each in-breath and each out-breath, so the turns don't feel abrupt; on screen it's "Pause".
enum BreathPace: String, Codable, CaseIterable {
    case steady46, gentle35

    var inhale: Duration {
        self == .steady46 ? .seconds(4) : .seconds(3)
    }

    var exhale: Duration {
        self == .steady46 ? .seconds(6) : .seconds(5)
    }

    /// The quiet after each in-breath and each out-breath; fixed, not a setting.
    static let rest = Duration.seconds(1)

    /// One breath: in, rest, out, rest.
    var cycle: Duration {
        inhale + exhale + Self.rest * 2
    }

    /// How far into a breath its out-breath starts.
    var exhaleStart: Duration {
        inhale + Self.rest
    }

    /// How long `phase` lasts.
    func length(of phase: Breath.Phase) -> Duration {
        switch phase {
        case .inhale: inhale
        case .exhale: exhale
        case .restAfterIn, .restAfterOut: Self.rest
        }
    }

    /// The ocean and the chime for an in- or out-breath, a file exactly as long as it. A rest has none: it's queued
    /// silence.
    func sound(for phase: Breath.Phase) -> String? {
        switch phase {
        case .inhale: "breathe_in_\(Int(inhale / .seconds(1)))"
        case .exhale: "breathe_out_\(Int(exhale / .seconds(1)))"
        case .restAfterIn, .restAfterOut: nil
        }
    }
}

/// Something that happens at a moment of a Breathe session, counted from Begin.
struct BreatheCue: Equatable {
    enum Action: Equatable {
        case voice(BreatheClip)
        /// An in- or out-breath starts: the ocean and the chime with voice, a tap or two in silent. The rests after
        /// them have no turn of their own.
        case turn(Breath.Phase)
    }

    let at: Duration
    let action: Action
}

/// A Breathe session worked out before it plays: the intro with voice, then every breath of the length chosen at the
/// pace chosen, with the voice's cues on the first two. The voice or the silence is the player's to choose as it plays,
/// as the person can switch between them; only the intro is decided at Begin.
struct BreathePlan {
    static let minuteOptions = [1, 3, 5, 10]
    /// The quiet between the intro and the first breath.
    static let afterIntro = Duration.milliseconds(600)
    /// How long after its turn a cue on breaths 1 and 2 starts, so the chime is heard first.
    static let cueDelay = Duration.milliseconds(150)
    static let voicedBreaths = 2
    /// How long after its out-breath turns a reminder starts.
    static let reminderDelay = Duration.milliseconds(300)
    /// No reminder in the breathing's last stretch, so the session ends in quiet.
    static let quietEnd = Duration.seconds(30)

    let minutes: Int
    let pace: BreathPace
    let breathCount: Int
    /// When the first breath starts.
    let breathingStart: Duration
    let cues: [BreatheCue]

    init(minutes: Int, pace: BreathPace, silent: Bool, clipLength: (BreatheClip) -> Duration) {
        self.minutes = minutes
        self.pace = pace
        let breathCount = Self.breaths(minutes: minutes, pace: pace)
        let breathingStart = silent ? .zero : clipLength(.intro) + Self.afterIntro
        self.breathCount = breathCount
        self.breathingStart = breathingStart
        var cues = silent ? [] : [BreatheCue(at: .zero, action: .voice(.intro))]
        for breath in 0 ..< breathCount {
            let inhale = breathingStart + pace.cycle * breath
            let exhale = inhale + pace.exhaleStart
            cues.append(BreatheCue(at: inhale, action: .turn(.inhale)))
            if breath < Self.voicedBreaths {
                cues.append(BreatheCue(at: inhale + Self.cueDelay, action: .voice(.breatheIn)))
            }
            cues.append(BreatheCue(at: exhale, action: .turn(.exhale)))
            if breath < Self.voicedBreaths {
                cues.append(BreatheCue(at: exhale + Self.cueDelay, action: .voice(.breatheOut)))
            }
        }
        let reminders = Self.reminderTimes(minutes: minutes).map { time in
            // The first out-breath from `time`.
            pace.cycle * Int(((time - pace.exhaleStart) / pace.cycle).rounded(.up)) + pace.exhaleStart
        }
        .filter { $0 < pace.cycle * breathCount - Self.quietEnd }
        .enumerated()
        .map { index, time in
            BreatheCue(at: breathingStart + time + Self.reminderDelay, action: .voice(Self.reminderClips[index % 2]))
        }
        self.cues = (cues + reminders).sorted { $0.at < $1.at }
    }

    /// The times of the reminders, counted from breath 1: once halfway through 3 minutes, every 2 minutes in longer
    /// sessions, and none in 1. Each falls on the first out-breath from its time, unless that's too near the end.
    private static func reminderTimes(minutes: Int) -> [Duration] {
        switch minutes {
        case 1: []
        case 3: [.seconds(90)]
        default: stride(from: 120, to: minutes * 60, by: 120).map { .seconds($0) }
        }
    }

    /// The reminders take turns at what they say.
    private static let reminderClips: [BreatheClip] = [.wander, .notice]

    /// How many whole breaths fit in `minutes` at `pace`.
    static func breaths(minutes: Int, pace: BreathPace) -> Int {
        Int(Duration.seconds(minutes * 60) / pace.cycle)
    }

    /// When the last breath's rest ends: every breath, the last included, is in, rest, out, rest.
    var breathingEnd: Duration {
        breathingStart + pace.cycle * breathCount
    }
}

/// Breathe's voice lines, by the bundled clip that says each.
enum BreatheClip: String {
    case intro = "breathe_intro"
    case breatheIn = "breathe_in"
    case breatheOut = "breathe_out"
    case wander = "breathe_wander"
    case notice = "breathe_notice"
    case end = "breathe_end"

    /// What the clip says, word for word, for the caption under the circle.
    var caption: LocalizedStringResource {
        switch self {
        case .intro:
            LocalizedStringResource(
                "tool.breathe.line.intro",
                defaultValue: "Let your shoulders drop. Follow the circle: in as it grows, out as it shrinks.",
            )
        case .breatheIn: LocalizedStringResource("tool.breathe.line.in", defaultValue: "Breathe in…")
        case .breatheOut: LocalizedStringResource("tool.breathe.line.out", defaultValue: "And out…")
        case .wander:
            LocalizedStringResource(
                "tool.breathe.line.wander",
                defaultValue: "If your mind wanders, that’s okay. Just come back.",
            )
        case .notice:
            LocalizedStringResource("tool.breathe.line.notice", defaultValue: "Notice the air, cooler in, warmer out.")
        case .end:
            LocalizedStringResource(
                "tool.breathe.line.end",
                defaultValue: "That’s it. Let your breath find its own pace again.",
            )
        }
    }
}
