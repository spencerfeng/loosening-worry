@testable import LooseningWorry
import Testing

/// Breathe v2's timeline, worked out before it plays: the breaths, the voice, the sound and the taps.
struct BreathePlanTests {
    @Test(arguments: [
        (BreathPace.steady46, [5, 15, 25, 50]),
        (.gentle35, [6, 18, 30, 60]),
    ])
    func `a length holds as many whole breaths as fit at the pace, rests included`(pace: BreathPace, counts: [Int]) {
        let plans = BreathePlan.minuteOptions.map { plan(minutes: $0, pace: pace) }

        #expect(BreathePlan.minuteOptions == [1, 3, 5, 10])
        #expect(plans.map(\.breathCount) == counts)
    }

    /// Clip lengths as the stand-in voice has them: the intro 7 seconds, the closing line 4, every other line 1.
    static func clip(_ clip: BreatheClip) -> Duration {
        switch clip {
        case .intro: .seconds(7)
        case .end: .seconds(4)
        default: .seconds(1)
        }
    }

    func plan(minutes: Int = 1, pace: BreathPace = .steady46, silent: Bool = false) -> BreathePlan {
        BreathePlan(minutes: minutes, pace: pace, silent: silent, clipLength: Self.clip)
    }

    @Test
    func `with voice, the intro comes first, breath 1 starts 0.6 seconds after it, and the out-breath after a rest`() {
        let plan = plan()

        #expect(plan.breathingStart == .milliseconds(7600))
        #expect(Array(plan.cues.prefix(5)) == [
            BreatheCue(at: .zero, action: .voice(.intro)),
            BreatheCue(at: .milliseconds(7600), action: .turn(.inhale)),
            BreatheCue(at: .milliseconds(7750), action: .voice(.breatheIn)),
            BreatheCue(at: .milliseconds(12600), action: .turn(.exhale)),
            BreatheCue(at: .milliseconds(12750), action: .voice(.breatheOut)),
        ])
    }

    @Test
    func `only breaths 1 and 2 are cued, every turn is marked, and the breathing ends after the last out-breath`() {
        let plan = plan()
        let voice = plan.cues.compactMap {
            if case let .voice(clip) = $0.action {
                clip
            } else {
                nil
            }
        }
        let turns = plan.cues.filter {
            if case .turn = $0.action {
                true
            } else {
                false
            }
        }

        #expect(voice == [.intro, .breatheIn, .breatheOut, .breatheIn, .breatheOut])
        #expect(turns.count == 10)
        #expect(turns.last == BreatheCue(at: .milliseconds(60600), action: .turn(.exhale)))
        // The last breath's rest included: 5 breaths of 12 seconds.
        #expect(plan.breathingEnd == .milliseconds(67600))
    }

    /// The rests are quiet: the chime and the taps mark the start of each in- and out-breath, and nothing else falls
    /// in between.
    @Test(arguments: [1, 3, 10])
    func `nothing is cued during a rest`(minutes: Int) {
        let plan = plan(minutes: minutes)

        let inPause = plan.cues.filter { cue in
            guard cue.at >= plan.breathingStart else { return false }
            let breath = BreathPattern.breath(at: cue.at - plan.breathingStart, pace: plan.pace, of: plan.breathCount)
            return breath.phase.isRest
        }
        #expect(inPause.isEmpty)
    }

    @Test
    func `at the gentle pace, the turns come 3 seconds in and 5 out, each with a rest after`() {
        let turns = plan(pace: .gentle35).cues.filter {
            if case .turn = $0.action {
                true
            } else {
                false
            }
        }

        #expect(turns.prefix(3).map(\.at) == [.milliseconds(7600), .milliseconds(11600), .milliseconds(17600)])
        #expect(turns.count == 12)
    }

    /// Silent has no intro to wait for, so the breathing starts at once.
    @Test
    func `begun silent, the first breath starts straight away`() {
        let plan = plan(silent: true)

        #expect(plan.breathingStart == .zero)
        #expect(plan.cues.first == BreatheCue(at: .zero, action: .turn(.inhale)))
        #expect(plan.breathingEnd == .seconds(60))
    }

    @Test(arguments: [
        (BreathPace.steady46, ["breathe_in_4", "breathe_out_6"]),
        (.gentle35, ["breathe_in_3", "breathe_out_5"])
    ])
    func `each phase has its own ocean and chime, as long as the phase`(pace: BreathPace, files: [String]) {
        #expect([pace.sound(for: .inhale), pace.sound(for: .exhale)] == files)
    }

    // MARK: - Reminders

    func reminders(_ plan: BreathePlan) -> [BreatheCue] {
        plan.cues.filter { $0.action == .voice(.wander) || $0.action == .voice(.notice) }
    }

    @Test
    func `a 1 minute session has no reminders`() {
        #expect(reminders(plan()).isEmpty)
    }

    /// Counted from breath 1, on the first out-breath from then, just after its chime.
    @Test(arguments: [(BreathPace.steady46, 101_300), (.gentle35, 94300)])
    func `a 3 minute session has one, on the out-breath after a minute and a half of breathing`(
        pace: BreathPace,
        ms: Int,
    ) {
        let plan = plan(minutes: 3, pace: pace)

        #expect(reminders(plan) == [
            BreatheCue(at: plan.breathingStart + .milliseconds(ms), action: .voice(.wander))
        ])
    }

    @Test
    func `longer sessions have one every 2 minutes, taking turns, and none in the last 30 seconds`() {
        let five = plan(minutes: 5)
        let ten = plan(minutes: 10)

        #expect(reminders(five).map(\.at) == [125_300, 245_300].map { five.breathingStart + .milliseconds($0) })
        #expect(reminders(ten).map(\.action) == [
            .voice(.wander), .voice(.notice), .voice(.wander), .voice(.notice),
        ])
        #expect(reminders(ten).allSatisfy { $0.at < ten.breathingEnd - .seconds(30) })
    }

    /// So they fall at the same point in the breathing, whichever way the session began.
    @Test
    func `begun silent, the reminders are planned at the same point in the breathing`() {
        #expect(reminders(plan(minutes: 3, silent: true)).map(\.at) == [.milliseconds(101_300)])
    }
}
