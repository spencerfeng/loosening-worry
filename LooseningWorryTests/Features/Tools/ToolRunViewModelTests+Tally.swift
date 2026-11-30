import Foundation
@testable import LooseningWorry
import Testing

/// The finish screen's "Note it has left you lighter 5 of 7 times".
extension ToolRunViewModelTests {
    /// A finished run of `tool`, waiting for its answer.
    func finishedRun(_ tool: QuickTool) -> ToolRunViewModel {
        let model = model(tool)
        model.play(now: start)
        model.end(now: start.addingTimeInterval(30))
        return model
    }

    /// Earlier answers count, and so does the one just given.
    @Test
    func `answering counts how often the tool has left the person lighter`() {
        sessions.saveEarlier(.noteIt, outcomes: [.lighter, .same, .lighter])
        let model = finishedRun(.noteIt)

        model.choose(.lighter)

        #expect(model.lighterTally == LighterTally(lighter: 3, total: 4))
    }

    /// Out of every run, as on Insights' trigger page: a run left unanswered counts toward the total, never as lighter.
    @Test
    func `runs left unanswered count toward the total`() {
        sessions.saveEarlier(.noteIt, outcomes: [.lighter, nil, .lighter, .same])
        let model = finishedRun(.noteIt)

        model.choose(.lighter)

        #expect(model.lighterTally == LighterTally(lighter: 3, total: 5))
    }

    /// Unanswered runs can take the lighter ones under half.
    @Test
    func `there's no tally when fewer than half of all runs were lighter`() {
        sessions.saveEarlier(.noteIt, outcomes: [.lighter, nil, nil, .lighter])
        let model = finishedRun(.noteIt)

        model.choose(.same)

        #expect(model.lighterTally == nil)
    }

    /// Unanswered runs say nothing yet, so they don't count toward the three answers it waits for.
    @Test
    func `the three runs it waits for are answered ones`() {
        sessions.saveEarlier(.noteIt, outcomes: [nil, nil, .lighter])
        let model = finishedRun(.noteIt)

        model.choose(.lighter)

        #expect(model.lighterTally == nil)
    }

    /// Shown after the answer, so it can't sway it.
    @Test
    func `there's no tally before the person answers`() {
        sessions.saveEarlier(.noteIt, outcomes: [.lighter, .lighter, .lighter])

        #expect(finishedRun(.noteIt).lighterTally == nil)
    }

    /// "1 of 1 times" says nothing yet.
    @Test(arguments: [0, 1])
    func `the tally waits for three answered runs`(earlier: Int) {
        sessions.saveEarlier(.noteIt, outcomes: Array(repeating: .lighter, count: earlier))
        let model = finishedRun(.noteIt)

        model.choose(.lighter)

        #expect(model.lighterTally == nil)
    }

    /// It's there to encourage; a low count could read as doing it wrong, and the screen already offers other tools.
    @Test
    func `there's no tally when fewer than half the runs were lighter`() {
        sessions.saveEarlier(.noteIt, outcomes: [.lighter, .same, .heavier])
        let model = finishedRun(.noteIt)

        model.choose(.same)

        #expect(model.lighterTally == nil)
    }

    @Test
    func `half the runs lighter is enough`() {
        sessions.saveEarlier(.noteIt, outcomes: [.lighter, .same, .lighter])
        let model = finishedRun(.noteIt)

        model.choose(.heavier)

        #expect(model.lighterTally == LighterTally(lighter: 2, total: 4))
    }

    /// It counts the answer showing now, once, however often it's changed.
    @Test
    func `changing the answer changes the tally`() {
        sessions.saveEarlier(.noteIt, outcomes: [.lighter, .same, .lighter])
        let model = finishedRun(.noteIt)
        model.choose(.lighter)

        model.choose(.same)

        #expect(model.lighterTally == LighterTally(lighter: 2, total: 4))
    }

    @Test
    func `another tool from the finish screen counts its own answers`() {
        sessions.saveEarlier(.noteIt, outcomes: [.lighter, .lighter, .lighter])
        sessions.saveEarlier(.breathe, outcomes: [.lighter, .same])
        let model = finishedRun(.noteIt)
        model.choose(.lighter)

        model.start(.breathe, now: start.addingTimeInterval(40))
        model.begin(now: start.addingTimeInterval(40))
        model.end(now: start.addingTimeInterval(70))
        model.choose(.lighter)

        #expect(model.lighterTally == LighterTally(lighter: 2, total: 3))
    }

    /// A run left unanswered earlier in the same sitting is one of the tool's runs, counted once.
    @Test
    func `the same tool again in a sitting counts the run left unanswered`() {
        sessions.saveEarlier(.noteIt, outcomes: [.lighter, .lighter])
        let model = finishedRun(.noteIt)

        model.start(.noteIt, now: start.addingTimeInterval(40))
        model.play(now: start.addingTimeInterval(40))
        model.end(now: start.addingTimeInterval(70))
        model.choose(.lighter)

        #expect(model.lighterTally == LighterTally(lighter: 3, total: 4))
    }

    /// Next time it wouldn't be there to count, so the totals would disagree.
    @Test
    func `a run that wasn't saved isn't counted`() {
        sessions.saveEarlier(.noteIt, outcomes: [.lighter, .lighter, .lighter])
        sessions.failing = true
        let model = finishedRun(.noteIt)

        model.choose(.lighter)

        #expect(model.lighterTally == nil)
    }

    /// Ended before Play, it isn't a session, though the finish screen still asks.
    @Test
    func `a run ended before it started isn't counted`() {
        sessions.saveEarlier(.noteIt, outcomes: [.lighter, .lighter, .lighter])
        let model = model(.noteIt)
        model.end(now: start.addingTimeInterval(10))

        model.choose(.lighter)

        #expect(model.lighterTally == nil)
    }

    /// A late tick mustn't finish the run again, reading back the answer just saved and counting it twice.
    @Test
    func `a tick after a guided run ends doesn't count its answer twice`() {
        sessions.saveEarlier(.breathe, outcomes: [.lighter, .lighter])
        let model = model(.breathe)
        model.begin(now: start)
        model.tick(now: start.addingTimeInterval(64.7))
        model.tick(now: start.addingTimeInterval(68.7))
        model.choose(.lighter)

        model.tick(now: start.addingTimeInterval(69))

        #expect(model.lighterTally == LighterTally(lighter: 3, total: 3))
    }

    /// The rest of the finish screen works as ever.
    @Test
    func `there's no tally when the earlier feelings can't be read`() {
        sessions.saveEarlier(.noteIt, outcomes: [.lighter, .lighter, .lighter])
        sessions.failingReads = true
        let model = finishedRun(.noteIt)

        model.choose(.lighter)

        #expect(model.lighterTally == nil)
    }
}
