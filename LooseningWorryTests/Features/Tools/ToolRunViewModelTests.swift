import Foundation
@testable import LooseningWorry
import Testing

@MainActor
final class ToolRunViewModelTests {
    let start = Date(timeIntervalSince1970: 1_793_000_000)
    /// Each test gets its own defaults for the remembered choices, so nothing leaks between tests or into the app.
    private let suiteName = "ToolRunViewModelTests.\(UUID().uuidString)"
    let choices: GuidedChoices
    let sessions = FakeSessionRecorder()
    let voice = FakeGuidedSound()

    init() throws {
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        choices = GuidedChoices(defaults: defaults)
    }

    /// A run of `tool` opened at the start, with the tests' own stored choices and a stand-in voice.
    func model(_ tool: QuickTool, loop: Loop? = nil, meeting trigger: OptionChoice? = nil) -> ToolRunViewModel {
        ToolRunViewModel(
            tool: tool,
            now: start,
            choices: choices,
            sound: voice,
            sessions: sessions,
            loop: loop,
            meeting: trigger,
        )
    }

    isolated deinit {
        choices.defaults.removePersistentDomain(forName: suiteName)
    }

    @Test(arguments: [
        (QuickTool.noteIt, Duration.seconds(90))
    ])
    func `a tool opens ready but stopped, with nothing elapsed, for its own length`(tool: QuickTool, length: Duration) {
        let model = model(tool)

        #expect(model.tool == tool)
        #expect(model.length == length)
        #expect(model.elapsed == .zero)
        #expect(model.stage == .running)
        #expect(model.isPaused)
        #expect(model.hasStarted == false)
    }

    /// The person starts the timer when they're ready, not when the tool opens.
    @Test
    func `the timer waits for Play`() {
        let model = model(.noteIt)

        model.tick(now: start.addingTimeInterval(30))
        #expect(model.elapsed == .zero)

        model.play(now: start.addingTimeInterval(30))
        model.tick(now: start.addingTimeInterval(36))
        #expect(model.hasStarted)
        #expect(model.isPaused == false)
        #expect(model.elapsed == .seconds(6))
    }

    @Test
    func `pausing stops the timer, and resuming carries on from where it was`() {
        let model = model(.noteIt)
        model.play(now: start)

        model.pause(now: start.addingTimeInterval(10))
        model.tick(now: start.addingTimeInterval(40))
        #expect(model.isPaused)
        #expect(model.elapsed == .seconds(10))

        model.play(now: start.addingTimeInterval(40))
        model.tick(now: start.addingTimeInterval(45))
        #expect(model.isPaused == false)
        #expect(model.elapsed == .seconds(15))
    }

    @Test
    func `ending early moves to the finish screen and keeps the time spent`() {
        let model = model(.noteIt)
        model.play(now: start)

        model.end(now: start.addingTimeInterval(20))
        model.tick(now: start.addingTimeInterval(50))

        #expect(model.stage == .finished)
        #expect(model.elapsed == .seconds(20))
    }

    @Test
    func `the finish screen starts with no answer, and the answer can be changed`() {
        let model = model(.noteIt)
        model.play(now: start)
        model.end(now: start.addingTimeInterval(30))
        #expect(model.outcome == nil)

        model.choose(.lighter)
        model.choose(.same)

        #expect(model.outcome == .same)
    }

    @Test(arguments: [
        (QuickTool.curious, QuickTool.breathe),
        (.noteIt, .breathe),
        (.beKind, .breathe),
        (.breathe, .curious),
    ])
    func `feeling heavier suggests Breathe, or Get curious after Breathe`(tool: QuickTool, suggested: QuickTool) {
        let model = model(tool)
        model.play(now: start)
        model.end(now: start.addingTimeInterval(30))

        model.choose(.heavier)

        #expect(model.suggestedTool == suggested)
    }

    @Test(arguments: [ToolOutcome?.none, .lighter, .same])
    func `only feeling heavier suggests another tool`(feeling: ToolOutcome?) {
        let model = model(.noteIt)
        model.play(now: start)
        model.end(now: start.addingTimeInterval(30))

        if let feeling {
            model.choose(feeling)
        }

        #expect(model.suggestedTool == nil)
    }

    @Test
    func `another tool from the finish screen opens fresh, waiting for Play`() {
        let model = model(.noteIt)
        model.play(now: start)
        model.pause(now: start.addingTimeInterval(10))
        model.end(now: start.addingTimeInterval(20))
        model.choose(.heavier)
        let later = start.addingTimeInterval(100)

        model.start(.noteIt, now: later)
        model.tick(now: later)
        #expect(model.tool == .noteIt)
        #expect(model.stage == .running)
        #expect(model.hasStarted == false)
        #expect(model.elapsed == .zero)
        #expect(model.outcome == nil)

        model.play(now: later)
        model.tick(now: later.addingTimeInterval(5))
        #expect(model.elapsed == .seconds(5))
    }

    /// A finished run stays finished, whatever plays it again, such as coming back to the app.
    @Test
    func `a finished run can't be played again`() {
        let model = model(.noteIt)
        model.play(now: start)
        model.end(now: start.addingTimeInterval(20))

        model.play(now: start.addingTimeInterval(30))
        model.tick(now: start.addingTimeInterval(40))

        #expect(model.stage == .finished)
        #expect(model.elapsed == .seconds(20))
    }

    /// Note it counts the time from the first word tapped; 1:30 is a target, not a limit.
    @Test
    func `a Note it timer runs past its length until the person ends it`() {
        let model = model(.noteIt)
        model.play(now: start)

        model.tick(now: start.addingTimeInterval(100))

        #expect(model.stage == .running)
        #expect(model.elapsed == .seconds(100))
    }

    /// Be kind goes at the person's own pace through its pages, so it has no length and no Play.
    @Test
    func `a Be kind run starts the moment it opens and never finishes on time`() {
        let model = model(.beKind)

        model.tick(now: start.addingTimeInterval(200))

        #expect(model.length == nil)
        #expect(model.hasStarted)
        #expect(model.stage == .running)
        #expect(model.elapsed == .seconds(200))
    }

    @Test
    func `a Be kind run opened from the finish screen starts straight away`() {
        let model = model(.noteIt)
        model.end(now: start.addingTimeInterval(20))
        let later = start.addingTimeInterval(100)

        model.start(.beKind, now: later)
        model.tick(now: later.addingTimeInterval(5))

        #expect(model.elapsed == .seconds(5))
    }

    /// Leaving the app pauses every tool; coming back carries on only where there's no Play to tap.
    @Test(arguments: [(QuickTool.noteIt, true), (.beKind, false)])
    func `after leaving the app, only Be kind carries on by itself`(tool: QuickTool, staysPaused: Bool) {
        let model = model(tool)
        model.play(now: start)

        model.leaveApp(now: start.addingTimeInterval(10))
        model.returnToApp(now: start.addingTimeInterval(60))
        model.tick(now: start.addingTimeInterval(65))

        #expect(model.isPaused == staysPaused)
        #expect(model.elapsed == (staysPaused ? .seconds(10) : .seconds(15)))
    }

    /// Only running out of time counts as finishing on time; End is the person's own doing, even at the last second.
    @Test(arguments: [59.0, 60.0, 75.0])
    func `ending is never finishing on time`(endsAt seconds: Double) {
        let model = model(.noteIt)
        model.play(now: start)

        model.end(now: start.addingTimeInterval(seconds))

        #expect(model.stage == .finished)
        #expect(model.finishedOnTime == false)
    }

    @Test
    func `another tool from the finish screen hasn't finished on time`() {
        let model = model(.breathe)
        model.begin(now: start)
        model.tick(now: start.addingTimeInterval(64.7))
        model.tick(now: start.addingTimeInterval(68.7))
        #expect(model.finishedOnTime)

        model.start(.noteIt, now: start.addingTimeInterval(70))

        #expect(model.finishedOnTime == false)
    }

    @Test
    func `a Be kind run ends on End with the time spent`() {
        let model = model(.beKind)

        model.end(now: start.addingTimeInterval(45))
        #expect(model.stage == .finished)
        #expect(model.elapsed == .seconds(45))
        #expect(model.finishedOnTime == false)
    }
}
