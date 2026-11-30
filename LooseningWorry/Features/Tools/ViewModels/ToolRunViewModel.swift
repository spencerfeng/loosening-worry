import Foundation
import Observation
import os

/// One run of a tool in the shared shell: its timer, then the finish screen's "How do you feel now?". The person
/// starts the timer, with Play or a tool's first tap, except in a paged tool, whose time runs from when it opens. A
/// guided tool opens on a start screen instead: Get curious chooses Short or Full and voice or silent, and Begin plays
/// its steps; Breathe chooses its length, pace and sound, and Begin plays its breaths.
@Observable @MainActor
final class ToolRunViewModel {
    enum Stage {
        /// A guided tool's start screen, before Begin.
        case choosing
        case running, finished
    }

    /// What couldn't be saved, for the finish screen to say.
    enum SaveFailure {
        case session, outcome
    }

    private(set) var tool: QuickTool
    private(set) var stage = Stage.running
    private(set) var elapsed = Duration.zero
    /// The answer to "How do you feel now?"; the person can leave it unanswered.
    private(set) var outcome: ToolOutcome?
    /// Whether the timer has been started yet, so Play can say Start rather than Resume.
    private(set) var hasStarted = false
    /// Whether the run ended because its guided session was over, rather than on End.
    private(set) var finishedOnTime = false
    /// How long the run is meant to last: Note it's target. A guided or paged tool has none.
    private(set) var length: Duration?
    /// The session, or the answer given on the finish screen, couldn't be saved; the finish screen says which.
    private(set) var saveFailure: SaveFailure?
    /// The guided session, Get curious's or Breathe's, from Begin until the run closes; `nil` for the other tools.
    private(set) var guided: any GuidedPlayer?
    /// Get curious's length, chosen on the start screen and kept for next time. Held here as well as in `choices`,
    /// which the start screen can't observe.
    private(set) var curiousLength: SessionLength
    /// Breathe's length in minutes and its pace, chosen on its start screen and kept for next time, held here for the
    /// same reason as `curiousLength`.
    private(set) var breatheMinutes: Int
    private(set) var breathePace: BreathPace

    private let choices: GuidedChoices
    private let sound: any GuidedSound
    private let sessions: any SessionRecording
    /// The loop just logged, for a tool started from Nice catch.
    private let loop: Loop?
    /// The trigger the person is meeting with this tool, for a run started from the logger's "Nothing yet, I'm in it
    /// now"; the run saves a loop of its own.
    private let meetingTrigger: OptionChoice?
    /// The loop the sitting's first saved session brought, which any further tools in the sitting join: one urge, one
    /// loop. `nil` until a session is saved.
    private(set) var meetingLoop: Loop?
    /// When the run started: on Play or the first tap, or for a paged tool, when it opened.
    private var startedAt: Date?
    /// Whether the person has engaged with a paged tool, which runs from the moment it opens; only then is it a
    /// session.
    private var hasEngaged = false
    /// The run saved as it ended, which the outcome is saved with.
    private var session: ToolSession?
    /// When the timer last started running; `nil` until Play, and while paused.
    private var runningSince: Date?
    /// The time run before the last pause.
    private var elapsedBefore = Duration.zero
    /// The mode chosen on the start screen, held here for the same reason as `curiousLength`.
    private var silentChoice: Bool
    /// Whether leaving the app paused a guided session, which coming back then resumes.
    private var pausedByLeaving = false
    /// This tool's outcomes from before this run, one per run and `nil` for one left unanswered, read as it finishes.
    private var earlierOutcomes: [ToolOutcome?] = []

    init(
        tool: QuickTool,
        now: Date,
        choices: GuidedChoices,
        sound: any GuidedSound,
        sessions: any SessionRecording,
        loop: Loop? = nil,
        meeting trigger: OptionChoice? = nil,
    ) {
        self.tool = tool
        self.choices = choices
        self.sound = sound
        self.sessions = sessions
        self.loop = loop
        meetingTrigger = trigger
        curiousLength = choices.curiousLength
        silentChoice = choices.silent(for: tool)
        breatheMinutes = choices.breatheMinutes
        breathePace = choices.breathePace
        open(tool, now: now)
        // Headphones unplugged or a call: the session waits for the person, as audio apps do.
        sound.onInterruption { [weak self] in
            self?.pause(now: .now)
        }
    }

    /// Whether the finish screen asks "How do you feel now?". A run from "Nothing yet" that saved no loop has nothing
    /// to keep the answer with, so it doesn't ask.
    var asksHowItFelt: Bool {
        meetingTrigger == nil || meetingLoop != nil
    }

    var isPaused: Bool {
        if let guided {
            return stage == .running && guided.isPaused
        }
        return stage == .running && runningSince == nil
    }

    /// Whether a guided tool vibrates instead of speaking; kept for next time, apart for each tool.
    var isSilent: Bool {
        guided?.isSilent ?? silentChoice
    }

    /// How many breaths Breathe's length holds at its pace, for the start screen's "18 breaths".
    var breathCount: Int {
        BreathePlan.breaths(minutes: breatheMinutes, pace: breathePace)
    }

    /// Whether a counted tool has run past its target length, which it carries on past until End.
    var isPastLength: Bool {
        guard let length else { return false }
        return elapsed > length
    }

    /// How often this tool has left the person lighter, counting the answer showing now. A run that wasn't saved
    /// isn't counted, as it won't be there to count next time.
    var lighterTally: LighterTally? {
        guard let outcome, session != nil else { return nil }
        return LighterTally(outcomes: earlierOutcomes + [outcome])
    }

    /// A tool to try next: after feeling heavier, Breathe; after Breathe, Get curious, if it didn't leave the person
    /// lighter.
    var suggestedTool: QuickTool? {
        if tool == .breathe {
            return outcome == .same || outcome == .heavier ? .curious : nil
        }
        return outcome == .heavier ? .breathe : nil
    }

    /// Brings the timer up to `now`; the shell calls it a few times a second.
    func tick(now: Date) {
        if let guided {
            guided.tick(now: now)
            if guided.isFinished, stage == .running {
                finishedOnTime = true
                finish(now: now)
            }
            return
        }
        advance(to: now)
    }

    func pause(now: Date) {
        guard stage == .running else { return }
        if let guided {
            guided.pause(now: now)
            return
        }
        advance(to: now)
        elapsedBefore = elapsed
        runningSince = nil
    }

    /// Leaving the app pauses the run, so it doesn't carry on unseen; a guided session with voice carries on, as it's
    /// listened to, with the screen locked too. Voice whose audio isn't running pauses like silent, as iOS would put
    /// the app to sleep mid-session.
    func leaveApp(now: Date) {
        if let guided {
            guard guided.isSilent || !sound.isActive, !isPaused else { return }
            pausedByLeaving = true
        }
        pause(now: now)
    }

    /// Coming back, a paged tool carries on by itself, having no Play to tap, as does a guided session that leaving
    /// paused; the others wait for the person.
    func returnToApp(now: Date) {
        if pausedByLeaving {
            pausedByLeaving = false
            play(now: now)
        }
        startIfPaged(now: now)
    }

    /// Play: starts the timer, or carries on after a pause.
    func play(now: Date) {
        guard isPaused else { return }
        if let guided {
            guided.resume(now: now)
            return
        }
        run(from: now)
    }

    /// Opens `tool` fresh in place of the run that just finished.
    func start(_ tool: QuickTool, now: Date) {
        open(tool, now: now)
    }

    /// End: straight to the finish screen, keeping the time spent.
    func end(now: Date) {
        advance(to: now)
        finish(now: now)
    }

    /// The answer to "How do you feel now?", saved with the session, and for a run started from "Nothing yet" as its
    /// loop's result too. If saving fails, the loop keeps the result it had.
    func choose(_ outcome: ToolOutcome) {
        self.outcome = outcome
        guard let session else { return }
        let earlierResult = meetingLoop.map { OptionChoice(id: $0.resultID, label: $0.resultLabel) }
        meetingLoop?.setResult(outcome.asResult)
        do {
            try sessions.setOutcome(outcome, on: session)
        } catch {
            Self.logger.error("Couldn't save the outcome with the session: \(error)")
            if let earlierResult {
                meetingLoop?.setResult(earlierResult)
            }
            saveFailure = .outcome
        }
    }

    /// A paged tool has no Play, so it tells the run when the person has engaged, such as turning past the first page.
    func markEngaged() {
        hasEngaged = true
    }

    /// Everything as a fresh run of `tool` has it.
    private func open(_ tool: QuickTool, now: Date) {
        self.tool = tool
        length = tool.length
        stage = tool.pacing == .guided ? .choosing : .running
        guided = nil
        silentChoice = choices.silent(for: tool)
        elapsed = .zero
        elapsedBefore = .zero
        outcome = nil
        hasStarted = false
        finishedOnTime = false
        hasEngaged = false
        pausedByLeaving = false
        startedAt = nil
        session = nil
        saveFailure = nil
        runningSince = nil
        startIfPaged(now: now)
    }

    /// Brings `elapsed` up to `now` while the timer runs.
    private func advance(to now: Date) {
        guard runningSince != nil else { return }
        elapsed = Self.time(before: elapsedBefore, since: runningSince, until: now)
    }

    private func run(from now: Date) {
        guard runningSince == nil else { return }
        if startedAt == nil {
            startedAt = now
        }
        hasStarted = true
        runningSince = now
    }

    private func startIfPaged(now: Date) {
        if tool.pacing == .paged {
            run(from: now)
        }
    }

    /// Once only: finishing again would read back the answer just saved as an earlier one. A guided session that ends
    /// early stops its voice.
    private func finish(now: Date) {
        guard stage != .finished else { return }
        guided?.stop(now: now)
        readEarlierOutcomes()
        record(now: now)
        runningSince = nil
        stage = .finished
    }

    /// Read before this run is saved, so its own answer is counted only once.
    private func readEarlierOutcomes() {
        do {
            earlierOutcomes = try sessions.outcomes(for: tool)
        } catch {
            Self.logger.error("Couldn't read the tool's earlier outcomes: \(error)")
            earlierOutcomes = []
        }
    }

    /// Saves the run as a session once it has really started: Play, Begin or a first tap, or for a paged tool, the
    /// person engaging. A run ended before then isn't one.
    ///
    /// It lasts the time actually spent running. Every tool of a sitting started from Nice catch belongs to its loop,
    /// as the person's response to it.
    private func record(now: Date) {
        let isSession = tool.pacing == .paged ? hasEngaged : hasStarted
        guard isSession, session == nil, let startedAt else { return }
        let sittingLoop = loop ?? meetingLoop ?? newMeetingLoop()
        do {
            session = try sessions.record(
                tool,
                startedAt: startedAt,
                duration: guided?.elapsed(at: now) ?? elapsed,
                loop: sittingLoop,
                guided: guided?.run,
            )
            if meetingTrigger != nil {
                meetingLoop = sittingLoop
            }
        } catch {
            Self.logger.error("Couldn't save the session: \(error)")
            saveFailure = .session
        }
    }

    /// For a run started from "Nothing yet", the loop its sitting saves: the trigger, this first tool, and not sure
    /// until the person answers. It has no noticing answer: the person met the urge before any habit ran, which is
    /// further along than either answer the logger asks about.
    private func newMeetingLoop() -> Loop? {
        guard let meetingTrigger else { return nil }
        let notSure = OptionChoice(.notSure, label: String(localized: StarterID.notSure.label))
        return Loop(trigger: meetingTrigger, behavior: tool.asBehavior, result: notSure)
    }

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "LooseningWorry", category: "Tools")

    /// `before`, plus the time from `since` to `now` if the clock is running.
    private static func time(before: Duration, since: Date?, until now: Date) -> Duration {
        guard let since else { return before }
        return before + .seconds(now.timeIntervalSince(since))
    }
}

// MARK: - Guided sessions

extension ToolRunViewModel {
    /// Get curious's session, from Begin until the run closes.
    var player: CuriousPlayer? {
        guided as? CuriousPlayer
    }

    /// Breathe's session, from Begin until the run closes.
    var breather: BreathePlayer? {
        guided as? BreathePlayer
    }

    /// Begin: the guided session plays from its start, as chosen on the start screen. Its time is the player's from
    /// here on.
    func begin(now: Date) {
        begin(now: now, breatheMinutes: breatheMinutes)
    }

    /// Begin, with Breathe's length given, as Another minute chooses its own.
    private func begin(now: Date, breatheMinutes minutes: Int) {
        guard stage == .choosing else { return }
        stage = .running
        startedAt = now
        hasStarted = true
        let guided: any GuidedPlayer = tool == .breathe
            ? BreathePlayer(minutes: minutes, pace: breathePace, silent: silentChoice, sound: sound)
            : CuriousPlayer(length: curiousLength, silent: silentChoice, voice: sound)
        self.guided = guided
        guided.begin(now: now)
    }

    /// Get curious's next step, which on the last step opens the finish screen.
    func next(now: Date) {
        player?.next(now: now)
        if player?.isFinished == true {
            finish(now: now)
        }
    }

    func previous(now: Date) {
        player?.previous(now: now)
    }

    func chooseCuriousLength(_ length: SessionLength) {
        guard stage == .choosing else { return }
        curiousLength = length
        choices.curiousLength = length
    }

    /// Voice or silent, on the start screen or at any time in the session; kept for next time, apart for each tool.
    func chooseSilent(_ silent: Bool) {
        silentChoice = silent
        choices.setSilent(silent, for: tool)
        guided?.setSilent(silent)
    }

    /// Do it again: Get curious straight back into a session, with the same length and mode.
    func again(now: Date) {
        open(.curious, now: now)
        begin(now: now)
    }
}

// MARK: - Breathe

extension ToolRunViewModel {
    /// Breathe's length, from the ones offered, before Begin; kept for next time.
    func chooseBreatheMinutes(_ minutes: Int) {
        guard stage == .choosing, BreathePlan.minuteOptions.contains(minutes) else { return }
        breatheMinutes = minutes
        choices.breatheMinutes = minutes
    }

    func chooseBreathePace(_ pace: BreathPace) {
        guard stage == .choosing else { return }
        breathePace = pace
        choices.breathePace = pace
    }

    /// Another minute: Breathe straight back into a 1 minute session, at the same pace and with the same sound. The
    /// length the person chose stays for next time.
    func anotherMinute(now: Date) {
        open(.breathe, now: now)
        begin(now: now, breatheMinutes: BreathePlan.minuteOptions[0])
    }
}
