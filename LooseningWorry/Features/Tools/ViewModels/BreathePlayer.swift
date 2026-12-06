import Foundation
import Observation

/// A Breathe session as it plays, on its own clock: the plan's cues as their moments come, the ocean and chime kept
/// one phase ahead so it never breaks, and the closing line after the last breath's rest. Voice or silent can change at
/// any time, and takes effect from the next cue.
@Observable @MainActor
final class BreathePlayer {
    let plan: BreathePlan
    private(set) var isSilent: Bool
    private(set) var isFinished = false

    private let sound: any GuidedSound
    /// When the clock last started running; `nil` before Begin, while paused and once finished.
    private var runningSince: Date?
    /// The time run before `runningSince`.
    private var ranBefore = Duration.zero
    /// The time of the last cue played, so each plays once.
    private var cuedThrough: Duration?
    /// The turn the ocean and chime are queued up to, by its place in the breathing; `nil` while it isn't playing.
    private var tonesThrough: Int?
    /// The line being said and when it started, for the caption.
    private var speaking: (clip: BreatheClip, at: Duration)?
    /// When the closing line ends the session, once it has started.
    private var endsAt: Duration?

    init(minutes: Int, pace: BreathPace, silent: Bool, sound: any GuidedSound) {
        plan = BreathePlan(minutes: minutes, pace: pace, silent: silent) { sound.length(of: $0.rawValue) }
        isSilent = silent
        self.sound = sound
    }

    var isPaused: Bool {
        runningSince == nil && !isFinished
    }

    func begin(now: Date) {
        runningSince = now
        tick(now: now)
    }

    /// Brings the session up to `now`: plays the cues whose moment has come, then once the breathing is over, the
    /// closing line, or in silent, straight to the end.
    func tick(now: Date) {
        guard !isFinished, runningSince != nil else { return }
        let time = elapsed(at: now)
        let due = plan.cues.filter { cue in cue.at <= time && cuedThrough.map { cue.at > $0 } ?? true }
        // Only the latest turn: any before it went by unheard.
        if
            let turn = due.last(where: {
                if case .turn = $0.action {
                    true
                } else {
                    false
                }
            })
        {
            play(turn, at: time)
        }
        for cue in due {
            if case .voice = cue.action {
                play(cue, at: time)
            }
        }
        if let last = due.last {
            cuedThrough = last.at
        }
        if time >= plan.breathingEnd, endsAt == nil {
            if isSilent {
                end(at: plan.breathingEnd)
            } else {
                sound.play(BreatheClip.end.rawValue)
                speaking = (.end, plan.breathingEnd)
                endsAt = plan.breathingEnd + sound.length(of: BreatheClip.end.rawValue)
            }
        }
        if let endsAt, time >= endsAt || isSilent {
            // Switched to silent during the closing line, there's nothing more to wait for.
            end(at: min(time, endsAt))
        }
    }

    func pause(now: Date) {
        guard !isPaused, !isFinished else { return }
        stopClock(at: now)
        sound.pause()
    }

    /// Carries on where it paused. In silent the audio stays let go; with voice, the line being said carries on, and
    /// the ocean and chime start again from where the breath is, as what was queued may be gone, such as after a call.
    func resume(now: Date) {
        guard isPaused else { return }
        runningSince = now
        guard !isSilent else { return }
        sound.resume()
        restartTones(at: elapsed(at: now))
    }

    /// Silent stops the voice and the ocean and lets go of the audio, so another app's can carry on; voice takes it
    /// back at once, so the session goes on with the screen locked, and the ocean starts again at the next turn.
    func setSilent(_ silent: Bool) {
        guard silent != isSilent else { return }
        isSilent = silent
        if silent {
            sound.stop()
            sound.clearTones()
            sound.release()
            tonesThrough = nil
            speaking = nil
        } else if !isFinished {
            sound.prepare()
        }
    }

    /// Ends the session where it is, as ✕ does.
    func stop(now: Date) {
        guard !isFinished else { return }
        sound.stop()
        end(at: elapsed(at: now))
    }

    /// The time the session has run as of `now`, pauses left out, which is what's saved.
    func elapsed(at now: Date) -> Duration {
        guard let runningSince else { return ranBefore }
        return ranBefore + .seconds(now.timeIntervalSince(runningSince))
    }

    /// Where the breathing is, or `nil` during the intro, while the circle rests.
    func breath(at now: Date) -> Breath? {
        let time = elapsed(at: now) - plan.breathingStart
        guard time >= .zero else { return nil }
        return BreathPattern.breath(at: time, pace: plan.pace, of: plan.breathCount)
    }

    /// The breathing still to come: the intro and the closing line aren't counted.
    func timeLeft(at now: Date) -> Duration {
        breathing - breathingDone(at: now)
    }

    /// How far through the breathing, from 0 to 1, for the continuous bar.
    func progress(at now: Date) -> Double {
        breathingDone(at: now) / breathing
    }

    private var breathing: Duration {
        plan.breathingEnd - plan.breathingStart
    }

    /// The breathing done as of `now`, from none during the intro to all of it.
    private func breathingDone(at now: Date) -> Duration {
        min(max(elapsed(at: now) - plan.breathingStart, .zero), breathing)
    }

    /// The line the voice is saying, word for word; `nil` between lines and in silent.
    func caption(at now: Date) -> LocalizedStringResource? {
        guard let speaking, elapsed(at: now) < speaking.at + sound.length(of: speaking.clip.rawValue) else {
            return nil
        }
        return speaking.clip.caption
    }

    /// The breaths whose out-breath has ended, saved to see whether people end early. The rest after it isn't
    /// breathing, so ending in the last rest has still breathed every breath.
    var breathsCompleted: Int {
        let breathing = ranBefore - plan.breathingStart
        guard breathing > .zero else { return 0 }
        return min(Int((breathing + BreathPace.rest) / plan.pace.cycle), plan.breathCount)
    }

    private func play(_ cue: BreatheCue, at time: Duration) {
        switch cue.action {
        case let .voice(clip):
            // A line whose moment went by unheard would only be over the breathing now.
            guard !isSilent, time < cue.at + sound.length(of: clip.rawValue) else { return }
            sound.play(clip.rawValue)
            speaking = (clip, cue.at)
        case let .turn(phase):
            if isSilent {
                if phase == .inhale {
                    sound.vibrate()
                } else {
                    sound.doubleTap()
                }
            } else if let through = tonesThrough, through < turnIndex(at: cue.at) {
                // Held up past a whole phase, the queue ran dry: queueing what was missed would leave it a phase off.
                restartTones(at: time)
            } else {
                queueTones(from: turnIndex(at: cue.at))
            }
        }
    }

    /// Keeps the ocean and chime one phase ahead of the turn just reached, starting it if it isn't playing. Each
    /// phase's file is followed by its rest.
    private func queueTones(from turn: Int) {
        let first = tonesThrough.map { $0 + 1 } ?? turn
        let turns = plan.breathCount * 2
        // Already queued past it, as when the ocean restarted on resuming before this turn was ticked.
        guard first <= turn + 1 else { return }
        for index in first ... turn + 1 where index < turns {
            if let file = plan.pace.sound(for: phase(of: index)) {
                sound.queue(file)
            }
            sound.queueRest(BreathPace.rest)
            tonesThrough = index
        }
    }

    /// The ocean and chime from `time` into the current phase, then the next phase queued after it; nothing before
    /// the first breath or after the last.
    private func restartTones(at time: Duration) {
        guard time >= plan.breathingStart, time < plan.breathingEnd else { return }
        let turn = turnIndex(at: time)
        let into = time - turnStart(turn)
        let length = plan.pace.length(of: phase(of: turn))
        sound.clearTones()
        if into < length, let file = plan.pace.sound(for: phase(of: turn)) {
            sound.queue(file, from: into)
            sound.queueRest(BreathPace.rest)
        } else {
            // In the rest after it: just what's left of the quiet.
            sound.queueRest(BreathPace.rest - (into - length))
        }
        tonesThrough = turn
        queueTones(from: turn)
    }

    private func phase(of turn: Int) -> Breath.Phase {
        turn.isMultiple(of: 2) ? .inhale : .exhale
    }

    /// When turn `turn` of the breathing comes, counted from Begin: each breath's in-breath, then its out-breath
    /// after the rest.
    private func turnStart(_ turn: Int) -> Duration {
        plan.breathingStart + plan.pace.cycle * (turn / 2) + (turn.isMultiple(of: 2) ? .zero : plan.pace.exhaleStart)
    }

    /// The turn that `time` falls in, counting the rest after a turn as part of it.
    private func turnIndex(at time: Duration) -> Int {
        let into = time - plan.breathingStart
        let breath = Int(into / plan.pace.cycle)
        let isExhale = into - plan.pace.cycle * breath >= plan.pace.exhaleStart
        return breath * 2 + (isExhale ? 1 : 0)
    }

    private func end(at time: Duration) {
        ranBefore = time
        runningSince = nil
        isFinished = true
        if !isSilent {
            sound.clearTones()
        }
        sound.release()
    }

    private func stopClock(at now: Date) {
        ranBefore = elapsed(at: now)
        runningSince = nil
    }
}
