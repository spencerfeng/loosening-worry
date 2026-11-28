import Foundation
@testable import LooseningWorry
import Synchronization
import Testing

/// Get curious in the shell: its start screen, the session, and what's saved.
extension ToolRunViewModelTests {
    func at(_ seconds: Double) -> Date {
        start.addingTimeInterval(seconds)
    }

    /// A Get curious run begun at the start, Short with voice unless the person chose otherwise before.
    func begun(meeting trigger: OptionChoice? = nil) -> ToolRunViewModel {
        let model = model(.curious, meeting: trigger)
        model.begin(now: start)
        return model
    }

    // MARK: - Start screen

    @Test
    func `the tool opens on its start screen, Short with voice the first time, with nothing playing`() {
        let model = model(.curious)

        #expect(model.stage == .choosing)
        #expect(model.curiousLength == .short)
        #expect(!model.isSilent)
        #expect(voice.calls.isEmpty)
    }

    @Test
    func `the length and mode chosen are there next time`() {
        let model = model(.curious)
        model.chooseCuriousLength(.full)
        model.chooseSilent(true)

        let next = self.model(.curious)

        #expect(next.curiousLength == .full)
        #expect(next.isSilent)
    }

    /// The start screen reads them, so it must hear when they change, or a tap would do nothing it can see.
    @Test(arguments: ["length", "mode"])
    func `choosing the length or the mode tells the start screen`(choice: String) {
        let model = model(.curious)
        let told = Mutex(false)
        withObservationTracking {
            _ = model.curiousLength
            _ = model.isSilent
        } onChange: {
            told.withLock { $0 = true }
        }

        if choice == "length" {
            model.chooseCuriousLength(.full)
        } else {
            model.chooseSilent(true)
        }

        #expect(told.withLock { $0 })
    }

    @Test
    func `ending before Begin saves nothing`() {
        let model = model(.curious)

        model.end(now: at(30))

        #expect(sessions.sessions.isEmpty)
    }

    @Test
    func `begin plays the chosen length's first line`() throws {
        let model = model(.curious)
        model.chooseCuriousLength(.full)

        model.begin(now: start)

        #expect(model.stage == .running)
        #expect(model.hasStarted)
        let player = try #require(model.player)
        #expect(player.steps.count == 9)
        #expect(voice.played == ["curious_01"])
    }

    @Test
    func `once begun, the length stays as it was chosen`() throws {
        let model = begun()

        model.chooseCuriousLength(.full)

        #expect(model.curiousLength == .short)
        #expect(try #require(model.player).steps.count == 5)
    }

    @Test
    func `begun silent, it vibrates instead`() {
        let model = model(.curious)
        model.chooseSilent(true)

        model.begin(now: start)

        #expect(voice.calls == [.vibrate])
    }

    // MARK: - The session

    @Test
    func `once the last step's pause is over, the finish screen opens and the session is saved in full`() throws {
        let model = begun()

        // Short with 4-second clips: 84 seconds.
        model.tick(now: at(83))
        #expect(model.stage == .running)
        model.tick(now: at(84))

        #expect(model.stage == .finished)
        #expect(model.finishedOnTime)
        let session = try #require(sessions.sessions.first)
        #expect(session.length == .short)
        #expect(!session.silent)
        #expect(session.stepsCompleted == 5)
        #expect(session.durationSeconds == 84)
    }

    @Test
    func `ending mid-session stops the voice and saves how far it got`() throws {
        let model = begun()
        model.next(now: at(3))

        model.end(now: at(10))

        #expect(model.stage == .finished)
        #expect(!model.finishedOnTime)
        #expect(voice.calls.last == .stop)
        #expect(try #require(sessions.sessions.first).stepsCompleted == 2)
    }

    @Test
    func `next on the last step opens the finish screen`() {
        let model = begun()
        for second in 1 ... 5 {
            model.next(now: at(Double(second)))
        }

        #expect(model.stage == .finished)
        #expect(sessions.sessions.count == 1)
    }

    @Test
    func `pausing holds the session, and the time saved is the time it ran`() throws {
        let model = begun()
        model.pause(now: at(2))
        #expect(model.isPaused)
        model.play(now: at(50))
        #expect(!model.isPaused)

        model.end(now: at(53))

        #expect(try #require(sessions.sessions.first).durationSeconds == 5)
    }

    /// Without the audio running, iOS would put the app to sleep with the screen locked, and the session with it.
    @Test
    func `switched from silent to voice, the audio starts at once, before the next line`() {
        let model = model(.curious)
        model.chooseSilent(true)
        model.begin(now: start)

        model.chooseSilent(false)

        #expect(voice.isActive)
        #expect(voice.played.isEmpty)
    }

    /// So another app's music or podcast carries on while the session is silent.
    @Test
    func `switched to silent mid-session, the audio is let go, and switched back, taken again`() {
        let model = begun()

        model.chooseSilent(true)
        #expect(!voice.isActive)
        model.chooseSilent(false)

        #expect(voice.isActive)
    }

    @Test
    func `with voice that couldn't start, leaving the app pauses the session and coming back carries on`() {
        voice.canStart = false
        let model = begun()

        model.leaveApp(now: at(5))
        #expect(model.isPaused)
        model.returnToApp(now: at(40))

        #expect(!model.isPaused)
    }

    @Test
    func `next while paused plays on, and the time after it is saved too`() throws {
        let model = begun()
        model.pause(now: at(2))

        model.next(now: at(50))
        // Steps 2 to 5 of Short with 4-second clips take 76 seconds.
        model.tick(now: at(126))

        #expect(model.stage == .finished)
        #expect(try #require(sessions.sessions.first).durationSeconds == 78)
    }

    @Test
    func `previous while paused replays the line, and the time after it is saved too`() throws {
        let model = begun()
        model.pause(now: at(2))

        model.previous(now: at(50))
        // On the first step it starts again: the whole 84 seconds.
        model.tick(now: at(134))

        #expect(voice.played.prefix(2) == ["curious_01", "curious_01"])
        #expect(model.stage == .finished)
        #expect(try #require(sessions.sessions.first).durationSeconds == 86)
    }

    @Test
    func `switching to silent mid-session is saved, and remembered for next time`() throws {
        let model = begun()

        model.chooseSilent(true)
        model.end(now: at(3))

        #expect(model.player?.isSilent == true)
        #expect(try #require(sessions.sessions.first).silent)
        #expect(self.model(.curious).isSilent)
    }

    // MARK: - Leaving the app

    @Test
    func `in silent mode, leaving the app pauses the session and coming back carries on`() {
        let model = model(.curious)
        model.chooseSilent(true)
        model.begin(now: start)

        model.leaveApp(now: at(2))
        #expect(model.isPaused)
        model.returnToApp(now: at(60))

        #expect(!model.isPaused)
        model.tick(now: at(65.9))
        #expect(model.player?.step.line == 1)
    }

    @Test
    func `with voice, leaving the app or locking the screen keeps it playing`() {
        let model = begun()

        model.leaveApp(now: at(2))

        #expect(!model.isPaused)
    }

    @Test
    func `paused by the person, it stays paused on coming back`() {
        let model = model(.curious)
        model.chooseSilent(true)
        model.begin(now: start)
        model.pause(now: at(1))

        model.leaveApp(now: at(2))
        model.returnToApp(now: at(3))

        #expect(model.isPaused)
    }

    @Test
    func `headphones unplugged or a call coming in pauses the session`() {
        let model = begun()

        voice.interrupt()

        #expect(model.isPaused)
    }

    // MARK: - After

    @Test
    func `do it again goes straight back into a session with the same length and mode`() {
        let model = model(.curious)
        model.chooseCuriousLength(.full)
        model.chooseSilent(true)
        model.begin(now: start)
        model.end(now: at(10))
        model.choose(.lighter)

        model.again(now: at(20))

        #expect(model.stage == .running)
        #expect(model.outcome == nil)
        #expect(model.player?.steps.count == 9)
        #expect(model.player?.isSilent == true)
        #expect(model.player?.step.line == 1)
    }

    @Test
    func `a sitting from Nothing yet saves its loop as Got curious`() throws {
        let model = begun(meeting: OptionChoice(.work, label: "Work"))

        model.end(now: at(10))
        model.choose(.lighter)

        let loop = try #require(model.meetingLoop)
        #expect(loop.behaviorLabel == "Got curious")
        #expect(loop.resultID == ToolOutcome.lighter.asResult.id)
    }
}
