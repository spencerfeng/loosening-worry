import Foundation
@testable import LooseningWorry
import Testing

/// A Get curious session, step by step: each line plays, then its pause, then the next.
@MainActor
struct CuriousPlayerTests {
    let start = Date(timeIntervalSince1970: 1_793_000_000)
    let voice = FakeCuriousVoice()

    func player(_ length: SessionLength = .short, silent: Bool = false) -> CuriousPlayer {
        CuriousPlayer(length: length, silent: silent, voice: voice)
    }

    func at(_ seconds: Double) -> Date {
        start.addingTimeInterval(seconds)
    }

    @Test
    func `a step lasts its clip and its pause, then the next line plays`() {
        let player = player()

        player.begin(now: start)
        #expect(player.step.line == 1)
        #expect(voice.played == ["curious_01"])

        // Line 1: a 4-second clip, then Short's 4-second pause.
        player.tick(now: at(7.9))
        #expect(player.step.line == 1)
        player.tick(now: at(8))
        #expect(player.step.line == 3)
        #expect(voice.played == ["curious_01", "curious_03"])
    }

    @Test
    func `silent shows the same steps for the same time, and vibrates at each instead of speaking`() {
        let player = player(silent: true)

        player.begin(now: start)
        player.tick(now: at(8))

        #expect(player.step.line == 3)
        #expect(voice.calls == [.vibrate, .vibrate])
    }

    @Test
    func `after the last step's pause, the session is finished`() {
        let player = player()
        player.begin(now: start)

        // Short: five 4-second clips, and pauses of 4, 22, 22, 12 and 4 seconds.
        player.tick(now: at(83.9))
        #expect(!player.isFinished)
        player.tick(now: at(84))
        #expect(player.isFinished)
    }

    @Test(arguments: ["time up", "next", "stop"])
    func `once the session is over, the audio is let go, so another app's can come back`(how: String) {
        let player = player()
        player.begin(now: start)
        player.next(now: at(1))
        #expect(voice.isActive)

        switch how {
        case "time up": player.tick(now: at(500))
        case "next": for second in 2 ... 5 {
                player.next(now: at(Double(second)))
            }
        default: player.stop(now: at(6))
        }

        #expect(player.isFinished)
        #expect(!voice.isActive)
    }

    // MARK: - Pause

    @Test
    func `pause stops the clock and the line, and resume carries on from there`() {
        let player = player()
        player.begin(now: start)

        player.pause(now: at(2))
        #expect(player.isPaused)
        player.tick(now: at(100))
        #expect(player.step.line == 1)

        player.resume(now: at(100))
        #expect(!player.isPaused)
        #expect(voice.calls == [.play("curious_01"), .pause, .resume])
        // 6 of line 1's 8 seconds were left.
        player.tick(now: at(105.9))
        #expect(player.step.line == 1)
        player.tick(now: at(106))
        #expect(player.step.line == 3)
    }

    @Test
    func `paused in the quiet after a line, resuming doesn't bring the line back`() {
        let player = player()
        player.begin(now: start)

        player.pause(now: at(5))
        player.resume(now: at(9))

        #expect(voice.calls == [.play("curious_01"), .pause])
    }

    @Test
    func `next while paused plays the next step`() {
        let player = player()
        player.begin(now: start)
        player.pause(now: at(2))

        player.next(now: at(3))

        #expect(!player.isPaused)
        #expect(player.step.line == 3)
        #expect(voice.played == ["curious_01", "curious_03"])
    }

    // MARK: - Voice and silent

    @Test
    func `switching to silent mid-line stops the voice and keeps the step's time`() {
        let player = player()
        player.begin(now: start)

        player.setSilent(true)

        #expect(player.isSilent)
        #expect(voice.calls == [.play("curious_01"), .stop])
        player.tick(now: at(8))
        #expect(player.step.line == 3)
        #expect(voice.calls.last == .vibrate)
    }

    @Test
    func `switching to voice mid-step leaves the line unsaid, and the next step is spoken`() {
        let player = player(silent: true)
        player.begin(now: start)

        player.setSilent(false)
        player.tick(now: at(8))

        #expect(voice.calls == [.vibrate, .play("curious_03")])
    }

    // MARK: - Time and progress

    @Test
    func `the time left counts down for the session and for the step, and the ring fills as the step plays`() {
        let player = player()
        #expect(player.timeLeft(at: start) == .seconds(84))
        player.begin(now: start)

        player.tick(now: at(2))
        #expect(player.timeLeft(at: at(2)) == .seconds(82))
        #expect(player.stepTimeLeft(at: at(2)) == .seconds(6))
        #expect(player.stepProgress(at: at(2)) == 0.25)

        // Skipping takes the rest of the step off the time left.
        player.next(now: at(2))
        #expect(player.timeLeft(at: at(2)) == .seconds(76))
        #expect(player.stepProgress(at: at(2)) == 0)
    }

    @Test
    func `the bar shows the steps done, the one playing and the ones to come`() {
        let player = player()
        player.begin(now: start)
        player.next(now: at(1))

        #expect(player.segments == [.done, .current, .ahead, .ahead, .ahead])
    }

    @Test
    func `steps completed counts each step reached, going back included`() {
        let player = player()
        #expect(player.stepsCompleted == 0)
        player.begin(now: start)
        #expect(player.stepsCompleted == 1)
        player.next(now: at(1))
        player.next(now: at(2))
        player.previous(now: at(3))

        #expect(player.stepsCompleted == 3)
    }

    // MARK: - Next and previous

    @Test
    func `next skips the rest of the step, stopping its line, and the next step gets its full time`() {
        let player = player()
        player.begin(now: start)

        player.next(now: at(2))

        #expect(player.step.line == 3)
        #expect(voice.calls == [.play("curious_01"), .stop, .play("curious_03")])
        // Line 3: a 4-second clip and a 22-second pause, from the moment Next was tapped.
        player.tick(now: at(27.9))
        #expect(player.step.line == 3)
        player.tick(now: at(28))
        #expect(player.step.line == 5)
    }

    @Test
    func `previous replays the step before, and on the first step starts it again`() {
        let player = player()
        player.begin(now: start)
        player.tick(now: at(10))
        #expect(player.step.line == 3)

        player.previous(now: at(12))
        #expect(player.step.line == 1)
        player.previous(now: at(13))
        #expect(player.step.line == 1)

        #expect(voice.played == ["curious_01", "curious_03", "curious_01", "curious_01"])
        player.tick(now: at(20.9))
        #expect(player.step.line == 1)
    }

    @Test
    func `next on the last step finishes the session`() {
        let player = player()
        player.begin(now: start)
        for second in 1 ... 4 {
            player.next(now: at(Double(second)))
        }
        #expect(player.isLastStep)
        #expect(!player.isFinished)

        player.next(now: at(5))

        #expect(player.isFinished)
    }
}
