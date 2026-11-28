import Foundation
import Observation

/// What a Get curious session plays through: the voice saying each line, or in silent mode a light vibration as each
/// step starts.
@MainActor
protocol CuriousVoice {
    /// How long `clip` takes to say, which sets its step's length in either mode.
    func length(of clip: String) -> Duration
    /// Whether the audio is running, which keeps the app awake with the screen locked.
    var isActive: Bool { get }
    /// Takes the audio now, before the next line plays, so the session goes on with the screen locked.
    func prepare()
    func play(_ clip: String)
    func pause()
    func resume()
    func stop()
    func vibrate()
    /// The session is over: lets go of the audio, so another app's music or podcast can carry on.
    func release()
    /// Tells `handler` when the audio is cut off: headphones unplugged, or a call coming in.
    func onInterruption(_ handler: @escaping @MainActor () -> Void)
}

/// A Get curious session, step by step: each step's line plays, then its pause, then the next step starts. A step
/// lasts its clip's length plus its pause, with voice or silent, so both keep the same rhythm.
@Observable @MainActor
final class CuriousPlayer {
    let length: SessionLength
    let steps: [CuriousStep]
    private(set) var index = 0
    private(set) var isSilent: Bool
    private(set) var isFinished = false

    private let voice: any CuriousVoice
    /// The time the current step ran before the last pause.
    private var stepBefore = Duration.zero
    /// When the clock last started running; `nil` before Begin and while paused.
    private var runningSince: Date?
    /// The session's time run before `runningSince`.
    private var ranBefore = Duration.zero

    init(length: SessionLength, silent: Bool, voice: any CuriousVoice) {
        self.length = length
        steps = CuriousScript.steps(for: length)
        isSilent = silent
        self.voice = voice
    }

    var step: CuriousStep {
        steps[index]
    }

    var isLastStep: Bool {
        index == steps.count - 1
    }

    var isPaused: Bool {
        runningSince == nil && !isFinished
    }

    func begin(now: Date) {
        startStep(at: 0, now: now)
    }

    /// Brings the session up to `now`: once a step's time is up, the next one starts, or after the last the session
    /// is finished.
    func tick(now: Date) {
        while !isFinished, let since = runningSince, stepTime(at: now) >= length(of: step) {
            let ended = since.addingTimeInterval((length(of: step) - stepBefore) / .seconds(1))
            if isLastStep {
                end(at: ended)
            } else {
                startStep(at: index + 1, now: ended)
            }
        }
    }

    func pause(now: Date) {
        guard !isPaused, !isFinished else { return }
        stepBefore = stepTime(at: now)
        stopClock(at: now)
        voice.pause()
    }

    /// Carries on where it paused, and the line with it if it was still being said.
    func resume(now: Date) {
        guard isPaused else { return }
        runningSince = now
        if !isSilent, stepBefore < voice.length(of: step.clip) {
            voice.resume()
        }
    }

    /// Switches between voice and silent without touching the time: a line being said stops, and a step already
    /// under way stays quiet until the next one. Silent lets go of the audio, so another app's can carry on; voice
    /// takes it back at once, so the session goes on with the screen locked.
    func setSilent(_ silent: Bool) {
        guard silent != isSilent else { return }
        isSilent = silent
        if silent {
            voice.stop()
            voice.release()
        } else if !isFinished {
            voice.prepare()
        }
    }

    /// Skips the rest of this step: the next one starts now, with its full time. On the last step it finishes.
    func next(now: Date) {
        guard !isFinished else { return }
        voice.stop()
        if isLastStep {
            end(at: now)
        } else {
            startStep(at: index + 1, now: now)
        }
    }

    /// Ends the session where it is, as ✕ does: the line being said stops.
    func stop(now: Date) {
        guard !isFinished else { return }
        voice.stop()
        end(at: now)
    }

    /// Replays the step before; on the first step, starts it again.
    func previous(now: Date) {
        guard !isFinished else { return }
        voice.stop()
        startStep(at: max(index - 1, 0), now: now)
    }

    /// The time the session has run as of `now`, pauses left out, which is what's saved.
    func elapsed(at now: Date) -> Duration {
        guard let runningSince else { return ranBefore }
        return ranBefore + .seconds(now.timeIntervalSince(runningSince))
    }

    /// The rest of this step and every step after it.
    func timeLeft(at now: Date) -> Duration {
        let later = steps[(index + 1)...].reduce(Duration.zero) { $0 + length(of: $1) }
        return stepTimeLeft(at: now) + later
    }

    func stepTimeLeft(at now: Date) -> Duration {
        max(length(of: step) - stepTime(at: now), .zero)
    }

    /// How far through this step, from 0 to 1, for the ring round Pause.
    func stepProgress(at now: Date) -> Double {
        min(stepTime(at: now) / length(of: step), 1)
    }

    enum Segment: Equatable {
        case done, current, ahead
    }

    /// The bar's segments, one per step.
    var segments: [Segment] {
        steps.indices.map { $0 < index ? .done : $0 == index ? .current : .ahead }
    }

    /// How many steps the session got to, saved to see whether people end early.
    private(set) var stepsCompleted = 0

    private func end(at now: Date) {
        stopClock(at: now)
        isFinished = true
        voice.release()
    }

    /// Adds the time since the clock last started to the session's, and stops it.
    private func stopClock(at now: Date) {
        ranBefore = elapsed(at: now)
        runningSince = nil
    }

    /// How long the current step has run as of `now`.
    private func stepTime(at now: Date) -> Duration {
        guard let runningSince else { return stepBefore }
        return stepBefore + .seconds(now.timeIntervalSince(runningSince))
    }

    private func startStep(at index: Int, now: Date) {
        self.index = index
        stepsCompleted = max(stepsCompleted, index + 1)
        stepBefore = .zero
        stopClock(at: now)
        runningSince = now
        if isSilent {
            voice.vibrate()
        } else {
            voice.play(step.clip)
        }
    }

    /// The step's clip, then its pause.
    private func length(of step: CuriousStep) -> Duration {
        voice.length(of: step.clip) + step.pause
    }
}
