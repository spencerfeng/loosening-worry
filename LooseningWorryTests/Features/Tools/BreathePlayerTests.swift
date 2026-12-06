import Foundation
@testable import LooseningWorry
import Testing

/// A Breathe session as it plays: the voice, the ocean and chime, the taps, the clock and the screen's words.
@MainActor
struct BreathePlayerTests {
    let start = Date(timeIntervalSince1970: 1_793_000_000)
    let sound = FakeGuidedSound()

    init() {
        // As the real clips nearly are: the intro 7 seconds, the closing line 4, the others 1.
        sound.clipLength = .seconds(1)
        sound.clipLengths = ["breathe_intro": .seconds(7), "breathe_end": .seconds(4)]
    }

    func at(_ seconds: Double) -> Date {
        start.addingTimeInterval(seconds)
    }

    func begun(minutes: Int = 1, silent: Bool = false) -> BreathePlayer {
        let player = BreathePlayer(minutes: minutes, pace: .steady46, silent: silent, sound: sound)
        player.begin(now: start)
        return player
    }

    @Test
    func `with voice it opens on the intro, the circle at rest, and nothing else yet`() {
        let player = begun()
        player.tick(now: at(7.5))

        #expect(sound.calls == [.play("breathe_intro")])
        #expect(player.breath(at: at(7.5)) == nil)
        #expect(player.caption(at: at(3)) == BreatheClip.intro.caption)
    }

    @Test
    func `breath 1 starts the ocean and chime, each phase with its rest, one phase ahead, cued just after the turn`() {
        let player = begun()
        player.tick(now: at(7.7))
        player.tick(now: at(7.8))

        #expect(sound.calls.dropFirst() == [
            .queue("breathe_in_4"), .rest(.seconds(1)), .queue("breathe_out_6"), .rest(.seconds(1)),
            .play("breathe_in"),
        ])
        #expect(player.breath(at: at(7.8))?.number == 1)
        #expect(player.caption(at: at(8)) == BreatheClip.breatheIn.caption)
        #expect(player.caption(at: at(9)) == nil)
    }

    @Test
    func `a whole session with voice plays every phase in turn, then the closing line, then it's finished`() {
        let player = begun()
        for tenth in 1 ... 720 {
            player.tick(now: at(Double(tenth) / 10))
        }

        #expect(sound.queued == Array(repeating: ["breathe_in_4", "breathe_out_6"], count: 5).flatMap(\.self))
        #expect(sound.played == [
            "breathe_intro",
            "breathe_in",
            "breathe_out",
            "breathe_in",
            "breathe_out",
            "breathe_end",
        ])
        #expect(player.isFinished)
        #expect(player.breathsCompleted == 5)
        #expect(player.elapsed(at: at(80)) == .milliseconds(71600))
    }

    @Test
    func `in silent, one tap as each in-breath starts and two as each out-breath does, and it ends with the breathing`() {
        let player = begun(silent: true)
        for second in 1 ... 60 {
            player.tick(now: at(Double(second)))
        }

        // Five breaths, and nothing in the rests.
        #expect(sound.calls == Array(repeating: [.vibrate, .doubleTap], count: 5).flatMap(\.self))
        #expect(player.caption(at: at(30)) == nil)
        #expect(player.isFinished)
        #expect(player.elapsed(at: at(70)) == .seconds(60))
    }

    @Test
    func `pausing holds the breath and the clock, and in silent, coming back doesn't take the audio`() {
        let player = begun(silent: true)
        player.tick(now: at(2))
        player.pause(now: at(2))
        sound.forgetCalls()

        player.tick(now: at(40))
        #expect(sound.calls.isEmpty)
        #expect(player.breath(at: at(40)) == player.breath(at: at(2)))
        player.resume(now: at(40))
        player.tick(now: at(43))

        #expect(sound.calls == [.doubleTap])
        #expect(!sound.isActive)
        #expect(player.elapsed(at: at(43)) == .seconds(5))
    }

    /// The queue may be gone after a pause, as when a call stops the audio, so the ocean and chime start again from
    /// where the breath is rather than playing on a phase off.
    @Test
    func `with voice, coming back from a pause starts the ocean and chime again where the breath is`() {
        let player = begun()
        player.tick(now: at(9))
        player.pause(now: at(9))
        sound.forgetCalls()

        player.resume(now: at(30))
        #expect(sound.calls == [
            .resume, .clearTones, .queueFrom("breathe_in_4", .milliseconds(1400)), .rest(.seconds(1)),
            .queue("breathe_out_6"), .rest(.seconds(1)),
        ])
        player.tick(now: at(33.7))

        #expect(sound.queued.suffix(2) == ["breathe_out_6", "breathe_in_4"])
    }

    /// Paused in the quiet after an in-breath: only what's left of the quiet, then the out-breath on time.
    @Test
    func `coming back during a rest, what's left of it comes first, then the next phase`() {
        let player = begun()
        player.tick(now: at(11.75))
        player.pause(now: at(11.75))
        sound.forgetCalls()

        player.resume(now: at(30))

        #expect(sound.calls == [
            .resume,
            .clearTones,
            .rest(.milliseconds(850)),
            .queue("breathe_out_6"),
            .rest(.seconds(1)),
        ])
    }

    @Test
    func `coming back from a pause in the intro leaves the ocean for breath 1`() {
        let player = begun()
        player.pause(now: at(3))
        sound.forgetCalls()

        player.resume(now: at(10))

        #expect(sound.calls == [.resume])
    }

    @Test
    func `switched to silent, the voice and the ocean stop and the audio is let go, and the next turn taps`() {
        let player = begun()
        player.tick(now: at(8))

        player.setSilent(true)
        #expect(sound.calls.suffix(2) == [.stop, .clearTones])
        #expect(!sound.isActive)
        player.tick(now: at(12.7))

        #expect(sound.calls.last == .doubleTap)
    }

    @Test
    func `switched back to voice, the audio is taken at once, and the ocean starts again at the next turn`() {
        let player = begun(silent: true)
        player.tick(now: at(1))

        player.setSilent(false)
        #expect(sound.isActive)
        sound.forgetCalls()
        player.tick(now: at(5.1))

        #expect(sound.calls == [
            .queue("breathe_out_6"),
            .rest(.seconds(1)),
            .queue("breathe_in_4"),
            .rest(.seconds(1)),
        ])
    }

    @Test
    func `the time left counts the breathing only, rests included`() {
        let player = begun()

        #expect(player.timeLeft(at: at(3)) == .seconds(60))
        // As breath 2's in-breath ends: "Breath 2 of 5 · 0:44 left".
        player.tick(now: at(23.6))
        #expect(abs(player.timeLeft(at: at(23.6)) / .seconds(1) - 44) < 0.001)
        #expect(player.timeLeft(at: at(70)) == .zero)
    }

    /// For 5 and 10 minutes' continuous bar: the breathing only, as the time left counts it.
    @Test
    func `the progress runs from empty at breath 1 to full as the breathing ends`() {
        let player = begun()

        #expect(player.progress(at: at(3)) == 0)
        #expect(abs(player.progress(at: at(37.6)) - 0.5) < 0.0001)
        #expect(player.progress(at: at(70)) == 1)
    }

    @Test
    func `stopped early, the voice stops and the breaths finished are counted`() {
        let player = begun(silent: true)
        player.tick(now: at(25))

        player.stop(now: at(25))

        #expect(player.isFinished)
        #expect(player.breathsCompleted == 2)
        #expect(sound.calls.last == .stop)
    }

    /// The rest after an out-breath isn't more breathing, so ending in the last one has still breathed every breath.
    @Test
    func `a breath counts once its out-breath ends, the last one included`() {
        let player = begun(silent: true)
        player.tick(now: at(59.5))

        player.stop(now: at(59.5))

        #expect(player.breathsCompleted == 5)
    }

    /// A line whose moment went by unheard, while the app was held up, isn't said late over the breathing.
    @Test
    func `a voice line that would already be over isn't said`() {
        let player = begun()

        player.tick(now: at(13))

        #expect(sound.played == ["breathe_intro", "breathe_out"])
    }

    /// Paused just after a turn, before the tick that would have played it.
    @Test
    func `a turn ticked after the ocean restarted isn't queued again`() {
        let player = begun()
        player.tick(now: at(12.5))
        player.pause(now: at(12.65))
        player.resume(now: at(20))
        sound.forgetCalls()

        player.tick(now: at(20.1))

        #expect(sound.queued.isEmpty)
    }

    /// Held up past a whole phase, the queue ran dry; queueing the missed phases would leave every chime a phase off.
    @Test
    func `held up past a whole phase, the ocean and chime start again where the breath is`() {
        let player = begun()
        player.tick(now: at(7.7))
        sound.forgetCalls()

        player.tick(now: at(22))

        #expect(sound.calls.filter { $0 != .play("breathe_in") && $0 != .play("breathe_out") } == [
            .clearTones, .queueFrom("breathe_in_4", .milliseconds(2400)), .rest(.seconds(1)), .queue("breathe_out_6"),
            .rest(.seconds(1)),
        ])
    }

    @Test
    func `switched to silent during the closing line, it finishes straight away`() {
        let player = begun()
        player.tick(now: at(67.7))

        player.setSilent(true)
        player.tick(now: at(68))

        #expect(player.isFinished)
        #expect(abs(player.elapsed(at: at(80)) / .seconds(1) - 68) < 0.001)
    }
}
