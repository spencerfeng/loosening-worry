import Foundation
@testable import LooseningWorry
import Synchronization
import Testing

/// Breathe in the shell: its start screen, the session, what's saved, and Another minute. Every clip of the stand-in
/// voice lasts 4 seconds, so with voice the first breath starts at 4.6 seconds and a 1 minute session ends at 68.6.
extension ToolRunViewModelTests {
    /// A Breathe run begun at the start, 1 minute at 4·6 with voice unless the person chose otherwise before.
    func breathing() -> ToolRunViewModel {
        let model = model(.breathe)
        model.begin(now: start)
        return model
    }

    // MARK: - Start screen

    @Test
    func `the Breathe start screen opens first, 1 minute at 4·6 with voice the first time, with nothing playing`() {
        let model = model(.breathe)

        #expect(model.stage == .choosing)
        #expect(model.breatheMinutes == 1)
        #expect(model.breathePace == .steady46)
        #expect(!model.isSilent)
        #expect(model.breathCount == 6)
        #expect(voice.calls.isEmpty)
    }

    @Test
    func `the breath count under the lengths follows the length and the pace`() {
        let model = model(.breathe)

        model.chooseBreatheMinutes(3)
        #expect(model.breathCount == 18)
        model.chooseBreathePace(.gentle35)
        #expect(model.breathCount == 22)
    }

    @Test
    func `the length, pace and sound chosen for Breathe are there next time, apart from Get curious's`() {
        let model = model(.breathe)
        model.chooseBreatheMinutes(10)
        model.chooseBreathePace(.gentle35)
        model.chooseSilent(true)

        let next = self.model(.breathe)

        #expect(next.breatheMinutes == 10)
        #expect(next.breathePace == .gentle35)
        #expect(next.isSilent)
        #expect(!self.model(.curious).isSilent)
    }

    @Test
    func `only the lengths offered can be chosen`() {
        let model = model(.breathe)

        model.chooseBreatheMinutes(2)

        #expect(model.breatheMinutes == 1)
    }

    @Test(arguments: ["length", "pace", "sound"])
    func `choosing on Breathe's start screen tells it`(choice: String) {
        let model = model(.breathe)
        let told = Mutex(false)
        withObservationTracking {
            _ = model.breatheMinutes
            _ = model.breathePace
            _ = model.isSilent
        } onChange: {
            told.withLock { $0 = true }
        }

        switch choice {
        case "length": model.chooseBreatheMinutes(5)
        case "pace": model.chooseBreathePace(.gentle35)
        default: model.chooseSilent(true)
        }

        #expect(told.withLock { $0 })
    }

    // MARK: - The session

    @Test
    func `begin plays the intro for the length and pace chosen`() throws {
        let model = model(.breathe)
        model.chooseBreatheMinutes(3)
        model.chooseBreathePace(.gentle35)

        model.begin(now: start)

        #expect(model.stage == .running)
        #expect(model.hasStarted)
        let breather = try #require(model.breather)
        #expect(breather.plan.minutes == 3)
        #expect(breather.plan.pace == .gentle35)
        #expect(voice.played == ["breathe_intro"])
    }

    @Test
    func `once begun, the length and pace stay as they were chosen`() throws {
        let model = breathing()

        model.chooseBreatheMinutes(5)
        model.chooseBreathePace(.gentle35)

        #expect(try #require(model.breather).plan.minutes == 1)
        #expect(model.breather?.plan.pace == .steady46)
    }

    @Test
    func `after the closing line, the finish screen opens and the session is saved in full`() throws {
        let model = breathing()

        model.tick(now: at(64.7))
        model.tick(now: at(68))
        #expect(model.stage == .running)
        model.tick(now: at(68.7))

        #expect(model.stage == .finished)
        #expect(model.finishedOnTime)
        let session = try #require(sessions.sessions.first)
        #expect(session.tool == .breathe)
        #expect(session.durationSeconds == 69)
        #expect(session.minutes == 1)
        #expect(session.pace == .steady46)
        #expect(!session.silent)
        #expect(session.breathsPlanned == 6)
        #expect(session.breathsCompleted == 6)
    }

    @Test
    func `ending mid-session stops the voice and saves the breaths finished`() throws {
        let model = model(.breathe)
        model.chooseSilent(true)
        model.begin(now: start)
        model.tick(now: at(25))

        model.end(now: at(25))

        #expect(model.stage == .finished)
        #expect(!model.finishedOnTime)
        let session = try #require(sessions.sessions.first)
        #expect(session.silent)
        #expect(session.breathsCompleted == 2)
        #expect(session.durationSeconds == 25)
    }

    @Test
    func `ending Breathe before Begin saves nothing`() {
        let model = model(.breathe)

        model.end(now: at(30))

        #expect(sessions.sessions.isEmpty)
    }

    @Test
    func `pausing Breathe holds it, and the time saved is the time it ran`() throws {
        let model = breathing()
        model.pause(now: at(2))
        #expect(model.isPaused)
        model.play(now: at(50))
        #expect(!model.isPaused)

        model.end(now: at(53))

        #expect(try #require(sessions.sessions.first).durationSeconds == 5)
    }

    @Test
    func `switching Breathe to silent mid-session is saved, and remembered for next time`() throws {
        let model = breathing()

        model.chooseSilent(true)
        model.end(now: at(3))

        #expect(model.breather?.isSilent == true)
        #expect(try #require(sessions.sessions.first).silent)
        #expect(self.model(.breathe).isSilent)
    }

    @Test
    func `with voice, leaving the app keeps Breathe playing; in silent, it pauses until coming back`() {
        let voiced = breathing()
        voiced.leaveApp(now: at(2))
        #expect(!voiced.isPaused)

        let silent = model(.breathe)
        silent.chooseSilent(true)
        silent.begin(now: start)
        silent.leaveApp(now: at(2))
        #expect(silent.isPaused)
        silent.returnToApp(now: at(30))
        #expect(!silent.isPaused)
    }

    @Test
    func `headphones unplugged or a call coming in pauses Breathe`() {
        let model = breathing()

        voice.interrupt()

        #expect(model.isPaused)
    }

    // MARK: - After

    @Test
    func `another minute goes straight into 1 minute with the same pace and sound, keeping the length chosen`() throws {
        let model = model(.breathe)
        model.chooseBreatheMinutes(5)
        model.chooseBreathePace(.gentle35)
        model.chooseSilent(true)
        model.begin(now: start)
        model.end(now: at(10))
        model.choose(.lighter)

        model.anotherMinute(now: at(20))

        #expect(model.stage == .running)
        #expect(model.outcome == nil)
        let breather = try #require(model.breather)
        #expect(breather.plan.minutes == 1)
        #expect(breather.plan.pace == .gentle35)
        #expect(breather.isSilent)
        #expect(self.model(.breathe).breatheMinutes == 5)
    }

    @Test(arguments: [ToolOutcome.same, .heavier])
    func `after Breathe, feeling the same or heavier suggests Get curious`(feeling: ToolOutcome) {
        let model = breathing()
        model.end(now: at(30))

        model.choose(feeling)

        #expect(model.suggestedTool == .curious)
    }

    @Test
    func `after Breathe, feeling lighter suggests nothing`() {
        let model = breathing()
        model.end(now: at(30))

        model.choose(.lighter)

        #expect(model.suggestedTool == nil)
    }
}
