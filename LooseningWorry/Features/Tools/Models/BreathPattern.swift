import Foundation

/// Where the breathing is at a moment, at a pace: in or out, how far through, and which breath, for the circle and
/// the words in it.
enum BreathPattern {
    /// Where the breathing is `time` into `count` breaths at `pace`. The last moment is the end of the last breath,
    /// not the start of another.
    static func breath(at time: Duration, pace: BreathPace, of count: Int) -> Breath {
        guard time < pace.cycle * count else { return Breath(phase: .exhale, progress: 1, number: count) }
        let cycles = max(time, .zero) / pace.cycle
        let number = Int(cycles.rounded(.down))
        let into = pace.cycle * (cycles - Double(number))
        return into < pace.inhale
            ? Breath(phase: .inhale, progress: into / pace.inhale, number: number + 1)
            : Breath(phase: .exhale, progress: (into - pace.inhale) / pace.exhale, number: number + 1)
    }

    /// How full the circle is for `breath`, from 0 to 1: it eases full over the in-breath and empty over the
    /// out-breath, slowest at the turns, as breathing is.
    static func size(of breath: Breath) -> Double {
        let eased = (1 - cos(.pi * breath.progress)) / 2
        return breath.phase == .inhale ? eased : 1 - eased
    }
}

/// A moment in the breathing.
struct Breath: Equatable {
    enum Phase {
        case inhale, exhale
    }

    let phase: Phase
    /// How far through the phase, from 0 to 1.
    let progress: Double
    /// Which breath of the run, counting from 1.
    let number: Int
}
