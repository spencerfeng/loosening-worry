import Foundation

/// Where the breathing is at a moment, at a pace: in, rest, out or rest, how far through, and which breath, for the
/// circle and the words in it.
enum BreathPattern {
    /// Where the breathing is `time` into `count` breaths at `pace`. The last moment is the end of the last breath's
    /// rest, not the start of another breath.
    static func breath(at time: Duration, pace: BreathPace, of count: Int) -> Breath {
        guard time < pace.cycle * count else { return Breath(phase: .restAfterOut, progress: 1, number: count) }
        let number = Int(max(time, .zero) / pace.cycle)
        var into = max(time, .zero) - pace.cycle * number
        for (phase, length) in phases(of: pace) {
            if into < length {
                return Breath(phase: phase, progress: into / length, number: number + 1)
            }
            into -= length
        }
        return Breath(phase: .restAfterOut, progress: 1, number: number + 1)
    }

    /// A breath's four phases in order, with how long each lasts.
    private static func phases(of pace: BreathPace) -> [(Breath.Phase, Duration)] {
        [
            (.inhale, pace.inhale),
            (.restAfterIn, BreathPace.rest),
            (.exhale, pace.exhale),
            (.restAfterOut, BreathPace.rest),
        ]
    }

    /// How full the circle is for `breath`, from 0 to 1: it eases full over the in-breath, holds full in the rest,
    /// eases empty over the out-breath and holds small in the next rest, slowest at the turns, as breathing is.
    static func size(of breath: Breath) -> Double {
        let eased = (1 - cos(.pi * breath.progress)) / 2
        return switch breath.phase {
        case .inhale: eased
        case .restAfterIn: 1
        case .exhale: 1 - eased
        case .restAfterOut: 0
        }
    }
}

/// A moment in the breathing.
struct Breath: Equatable {
    enum Phase {
        case inhale, restAfterIn, exhale, restAfterOut

        /// Whether it's one of the rests, when the circle holds still, reads "Pause", and nothing is said.
        var isRest: Bool {
            self == .restAfterIn || self == .restAfterOut
        }
    }

    let phase: Phase
    /// How far through the phase, from 0 to 1.
    let progress: Double
    /// Which breath of the run, counting from 1.
    let number: Int
}
