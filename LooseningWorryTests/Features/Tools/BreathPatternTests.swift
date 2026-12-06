@testable import LooseningWorry
import Testing

struct BreathPatternTests {
    @Test(arguments: [(BreathPace.steady46, 4, 6, 12), (.gentle35, 3, 5, 10)])
    func `each pace breathes in and out for its own seconds, with a second's rest after each`(
        pace: BreathPace,
        inhale: Int,
        exhale: Int,
        cycle: Int,
    ) {
        #expect(pace.inhale == .seconds(inhale))
        #expect(pace.exhale == .seconds(exhale))
        #expect(BreathPace.rest == .seconds(1))
        #expect(pace.cycle == .seconds(cycle))
    }

    @Test(arguments: [
        (BreathPace.steady46, 0.0, Breath.Phase.inhale, 0.0, 1),
        (.steady46, 2.0, .inhale, 0.5, 1),
        (.steady46, 4.0, .restAfterIn, 0.0, 1),
        (.steady46, 4.5, .restAfterIn, 0.5, 1),
        (.steady46, 5.0, .exhale, 0.0, 1),
        (.steady46, 8.0, .exhale, 0.5, 1),
        (.steady46, 11.0, .restAfterOut, 0.0, 1),
        (.steady46, 12.0, .inhale, 0.0, 2),
        (.steady46, 25.0, .inhale, 0.25, 3),
        (.gentle35, 9.5, .restAfterOut, 0.5, 1),
        (.gentle35, 14.0, .exhale, 0.0, 2),
    ])
    func `the breath at a moment says which phase, how far through, and which breath`(
        pace: BreathPace,
        seconds: Double,
        phase: Breath.Phase,
        progress: Double,
        number: Int,
    ) {
        let breath = BreathPattern.breath(at: .seconds(seconds), pace: pace, of: 6)

        #expect(breath.phase == phase)
        #expect(abs(breath.progress - progress) < 0.0001)
        #expect(breath.number == number)
    }

    /// The end of the last breath, its rest included, is the end of the run, not the start of another.
    @Test
    func `a run's last moment is the end of its last breath's rest`() {
        let breath = BreathPattern.breath(at: .seconds(72), pace: .steady46, of: 6)

        #expect(breath == Breath(phase: .restAfterOut, progress: 1, number: 6))
    }

    func size(_ seconds: Double) -> Double {
        BreathPattern.size(of: BreathPattern.breath(at: .seconds(seconds), pace: .steady46, of: 6))
    }

    @Test
    func `the circle fills over the in-breath, holds full in the rest, empties over the out-breath and holds small`() {
        #expect(size(0) == 0)
        #expect(size(4) == 1)
        #expect(size(4.5) == 1)
        #expect(size(5) == 1)
        #expect(abs(size(10.999)) < 0.001)
        #expect(size(11.5) == 0)
        #expect(size(12) == 0)
    }

    @Test
    func `the circle only grows on the in-breath and only shrinks on the out-breath`() {
        let inhale = stride(from: 0.0, through: 4.0, by: 0.25).map(size)
        let exhale = stride(from: 5.0, through: 11.0, by: 0.25).map(size)

        #expect(zip(inhale, inhale.dropFirst()).allSatisfy { $0 < $1 })
        #expect(zip(exhale.dropLast(), exhale.dropFirst().dropLast()).allSatisfy { $0 > $1 })
    }
}
