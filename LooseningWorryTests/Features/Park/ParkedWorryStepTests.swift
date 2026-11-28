import Foundation
@testable import LooseningWorry
import Testing

/// Ticking a step off on the Parked worries screen.
@MainActor
struct ParkedWorryStepTests {
    private struct SaveFailed: Error {}

    private func stepped() -> ParkedWorry {
        let worry = ParkedWorry(text: "Presentation", checkBackAt: ParkItViewModelTests.day(28))
        worry.stepText = "Run through the slides"
        return worry
    }

    @Test
    func `ticking a step marks it done, and ticking it again opens it`() throws {
        let worry = stepped()

        try worry.toggleStep(now: ParkItViewModelTests.now) {}
        #expect(worry.stepDoneAt == ParkItViewModelTests.now)

        try worry.toggleStep(now: ParkItViewModelTests.now) {}
        #expect(worry.stepDoneAt == nil)
    }

    @Test
    func `if the tick can't be saved, the step goes back to how it was`() {
        let worry = stepped()

        #expect(throws: SaveFailed.self) {
            try worry.toggleStep(now: ParkItViewModelTests.now) { throw SaveFailed() }
        }
        #expect(worry.stepDoneAt == nil)
    }
}
