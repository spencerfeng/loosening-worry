import Foundation

/// A guided session the run plays, Get curious's or Breathe's, on its own clock: the run starts, pauses and ends it
/// the same way whichever it is.
@MainActor
protocol GuidedPlayer: AnyObject {
    var isPaused: Bool { get }
    var isFinished: Bool { get }
    var isSilent: Bool { get }
    /// What the session saves beyond the other tools.
    var run: GuidedRun { get }
    func begin(now: Date)
    func tick(now: Date)
    func pause(now: Date)
    func resume(now: Date)
    func setSilent(_ silent: Bool)
    /// Ends the session where it is, as ✕ does.
    func stop(now: Date)
    /// The time the session has run as of `now`, pauses left out, which is what's saved.
    func elapsed(at now: Date) -> Duration
}

extension CuriousPlayer: GuidedPlayer {
    var run: GuidedRun {
        .curious(CuriousRun(length: length, silent: isSilent, stepsCompleted: stepsCompleted))
    }
}

extension BreathePlayer: GuidedPlayer {
    var run: GuidedRun {
        .breathe(BreatheRun(
            minutes: plan.minutes,
            pace: plan.pace,
            silent: isSilent,
            breathsPlanned: plan.breathCount,
            breathsCompleted: breathsCompleted,
        ))
    }
}
