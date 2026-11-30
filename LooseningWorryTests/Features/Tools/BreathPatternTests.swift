@testable import LooseningWorry
import Testing

struct BreathPatternTests {
    @Test(arguments: [(BreathPace.steady46, 4, 6), (.gentle35, 3, 5)])
    func `each pace breathes in and out for its own seconds`(pace: BreathPace, inhale: Int, exhale: Int) {
        #expect(pace.inhale == .seconds(inhale))
        #expect(pace.exhale == .seconds(exhale))
        #expect(pace.cycle == .seconds(inhale + exhale))
    }

    @Test(arguments: [
        (BreathPace.steady46, 0.0, Breath.Phase.inhale, 0.0, 1),
        (.steady46, 2.0, .inhale, 0.5, 1),
        (.steady46, 4.0, .exhale, 0.0, 1),
        (.steady46, 7.0, .exhale, 0.5, 1),
        (.steady46, 21.0, .inhale, 0.25, 3),
        (.gentle35, 3.0, .exhale, 0.0, 1),
        (.gentle35, 12.0, .exhale, 0.2, 2),
    ])
    func `the breath at a moment says in or out, how far through, and which breath`(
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

    /// The end of the last breath is the end of the run, not the start of another.
    @Test
    func `a run's last moment is the end of its last breath`() {
        let breath = BreathPattern.breath(at: .seconds(60), pace: .steady46, of: 6)

        #expect(breath == Breath(phase: .exhale, progress: 1, number: 6))
    }

    @Test
    func `the circle is smallest as a breath begins, fullest at the turn, and smallest again as it ends`() {
        func size(_ seconds: Double) -> Double {
            BreathPattern.size(of: BreathPattern.breath(at: .seconds(seconds), pace: .steady46, of: 6))
        }

        #expect(size(0) == 0)
        #expect(size(4) == 1)
        #expect(abs(size(9.999)) < 0.001)
        #expect(size(10) == 0)
    }

    @Test
    func `the circle only grows on the in-breath and only shrinks on the out-breath`() {
        func size(_ seconds: Double) -> Double {
            BreathPattern.size(of: BreathPattern.breath(at: .seconds(seconds), pace: .steady46, of: 6))
        }
        let inhale = stride(from: 0.0, through: 4.0, by: 0.25).map(size)
        let exhale = stride(from: 4.0, through: 10.0, by: 0.25).map(size)

        #expect(zip(inhale, inhale.dropFirst()).allSatisfy { $0 < $1 })
        #expect(zip(exhale.dropLast(), exhale.dropFirst().dropLast()).allSatisfy { $0 > $1 })
    }
}
