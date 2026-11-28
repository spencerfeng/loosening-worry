import Foundation

/// Every parked worry, as the Parked worries screen, Home and Insights show them.
struct ParkedWorries {
    /// How the answered worries turned out: "7 of 10 turned out fine".
    struct Summary: Equatable {
        let fine: Int
        let coped: Int
        let asBadAsFeared: Int

        var total: Int {
            fine + coped + asBadAsFeared
        }
    }

    /// Home's card: a check-back due comes first, then open steps.
    enum HomeCard: Equatable {
        case checkBack(count: Int)
        case nextSteps(count: Int)
    }

    let all: [ParkedWorry]

    init(_ all: [ParkedWorry]) {
        self.all = all
    }

    /// The numbers need a few answers to mean something: `nil` before three. Too soon to tell isn't an answer.
    var summary: Summary? {
        let outcomes = all.compactMap(\.outcome)
        guard outcomes.count >= 3 else { return nil }
        return Summary(
            fine: outcomes.count { $0 == .turnedOutFine },
            coped: outcomes.count { $0 == .hardButCoped },
            asBadAsFeared: outcomes.count { $0 == .asBadAsFeared },
        )
    }

    /// Not answered yet, the soonest check-back first. A step's worry waits too: both paths are asked about.
    var waiting: [ParkedWorry] {
        all.filter { $0.outcome == nil }.sorted { $0.checkBackAt < $1.checkBackAt }
    }

    /// Answered, the newest answer first.
    var turnedOut: [ParkedWorry] {
        all.filter { $0.outcome != nil }
            .sorted { ($0.answeredAt ?? .distantPast) > ($1.answeredAt ?? .distantPast) }
    }

    /// Every step, done or not, the newest first; a done one shows struck through.
    var nextSteps: [ParkedWorry] {
        all.filter { $0.stepText != nil }.sorted { $0.createdAt > $1.createdAt }
    }

    /// Steps not ticked yet.
    var openSteps: Int {
        nextSteps.count { $0.stepDoneAt == nil }
    }

    /// Waiting worries whose check-back day has begun, the oldest first.
    func due(now: Date) -> [ParkedWorry] {
        waiting.filter { $0.checkBackAt <= now }
    }

    /// A waiting row's line: "How did it turn out?" once due, else "Check back tomorrow", "Check back Saturday" or
    /// "Check back next Wednesday", as the done screen put it.
    static func checkBackLine(for worry: ParkedWorry, now: Date, calendar: Calendar) -> LocalizedStringResource {
        guard worry.checkBackAt > now else {
            return LocalizedStringResource("park.list.due", defaultValue: "How did it turn out?")
        }
        switch ParkDay.relative(worry.checkBackAt, now: now, calendar: calendar) {
        case .tomorrow:
            return LocalizedStringResource("park.list.checkBack.tomorrow", defaultValue: "Check back tomorrow")
        case let .weekday(day):
            return LocalizedStringResource("park.list.checkBack.weekday", defaultValue: "Check back \(day)")
        case let .nextWeekday(day):
            return LocalizedStringResource("park.list.checkBack.nextWeekday", defaultValue: "Check back next \(day)")
        }
    }

    /// Changes whenever the reminder could ask about something different: which worries wait, and for which day.
    var reminderKey: Set<ReminderEntry> {
        Set(waiting.map { ReminderEntry(worry: ObjectIdentifier($0), checkBackAt: $0.checkBackAt) })
    }

    /// A waiting worry and its check-back day.
    struct ReminderEntry: Hashable {
        let worry: ObjectIdentifier
        let checkBackAt: Date
    }

    func homeCard(now: Date) -> HomeCard? {
        let due = due(now: now).count
        if due > 0 {
            return .checkBack(count: due)
        }
        return openSteps > 0 ? .nextSteps(count: openSteps) : nil
    }
}
