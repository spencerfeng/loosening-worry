import Foundation
import Observation
import os

/// How long a parked worry waits before the check-back.
enum ParkWait: CaseIterable {
    case tomorrow, inThreeDays, inAWeek

    var days: Int {
        switch self {
        case .tomorrow: 1
        case .inThreeDays: 3
        case .inAWeek: 7
        }
    }

    /// The check-back day, from the start of the day the wait begins: due all of that day.
    func checkBackDay(from now: Date, calendar: Calendar) -> Date {
        let today = calendar.startOfDay(for: now)
        return calendar.date(byAdding: .day, value: days, to: today) ?? today
    }
}

/// Park a worry: the worry in one sentence, then either one small step or a day to check back, then done.
@Observable
@MainActor
final class ParkItViewModel {
    enum Step: Equatable {
        case worry, choice, step, park, done
    }

    /// A step's check-back is fixed, so it stays a step rather than a reminder.
    static let stepWait = ParkWait.inThreeDays

    private(set) var step = Step.worry
    /// The worry, in one sentence.
    var worry = ""
    /// The small step, on the step path.
    var stepText = ""
    /// When to check back, on the park path.
    var wait = ParkWait.inThreeDays
    /// The last try at saving failed; the screen says so, and the button tries again.
    private(set) var saveFailed = false
    /// The worry as saved, once done.
    private(set) var saved: ParkedWorry?
    /// The loop it's parked from, on Nice catch; `nil` when opened as a tool.
    let loop: Loop?

    init(loop: Loop? = nil) {
        self.loop = loop
    }

    /// The worry as it's played back and saved, without stray spaces.
    var writtenWorry: String {
        Self.trimmed(worry)
    }

    /// Whether the worry step's Next can go on: something is written.
    var canContinue: Bool {
        !writtenWorry.isEmpty
    }

    /// On from the worry, once something is written.
    func next() {
        guard step == .worry, canContinue else { return }
        step = .choice
    }

    /// "Yes, one small thing."
    func chooseStep() {
        guard step == .choice else { return }
        step = .step
    }

    /// "Not really, not right now."
    func choosePark() {
        guard step == .choice else { return }
        step = .park
    }

    /// Whether the step or park screen's button can save: a step needs its words.
    var canSave: Bool {
        switch step {
        case .step: !Self.trimmed(stepText).isEmpty
        case .park: true
        default: false
        }
    }

    /// Saves the worry through `store`, checked back on the day its wait ends, from the start of that day. If `store`
    /// throws, it stays to try again with `saveFailed` set.
    func save(now: Date, calendar: Calendar, _ store: (ParkedWorry) throws -> Void) {
        guard canSave else { return }
        let isStep = step == .step
        let wait = isStep ? Self.stepWait : wait
        let parked = ParkedWorry(text: writtenWorry, checkBackAt: wait.checkBackDay(from: now, calendar: calendar))
        parked.createdAt = now
        parked.loop = loop
        if isStep {
            parked.stepText = Self.trimmed(stepText)
        }
        do {
            try store(parked)
        } catch {
            Self.logger.error("Couldn't park a worry: \(error)")
            saveFailed = true
            return
        }
        saveFailed = false
        saved = parked
        step = .done
    }

    /// Notifications aren't allowed, so the check-back will only show in the app.
    private(set) var notificationsOff = false

    /// Once parked: asks for notifications if this device hasn't been asked yet (iOS asks once), and notes when
    /// they're off.
    func checkNotifications(with scheduler: any ReminderScheduler) async {
        notificationsOff = await !scheduler.isAllowed()
    }

    /// Under the done screen's text when notifications are off.
    var notificationsNote: LocalizedStringResource? {
        notificationsOff
            ? LocalizedStringResource(
                "park.done.notificationsOff",
                defaultValue: "Notifications are off, so you'll find it on Home.",
            )
            : nil
    }

    /// The done screen's title, once saved: "Step saved", or "Parked until Saturday".
    func doneTitle(now: Date, calendar: Calendar) -> LocalizedStringResource? {
        guard let saved else { return nil }
        if saved.stepText != nil {
            return LocalizedStringResource("park.done.step.title", defaultValue: "Step saved")
        }
        switch ParkDay.relative(saved.checkBackAt, now: now, calendar: calendar) {
        case .tomorrow:
            return LocalizedStringResource("park.done.parked.tomorrow", defaultValue: "Parked until tomorrow")
        case let .weekday(day):
            return LocalizedStringResource("park.done.parked.weekday", defaultValue: "Parked until \(day)")
        case let .nextWeekday(day):
            return LocalizedStringResource("park.done.parked.nextWeekday", defaultValue: "Parked until next \(day)")
        }
    }

    /// The line under the done screen's title, once saved.
    func doneText(now _: Date, calendar: Calendar) -> LocalizedStringResource? {
        guard let saved else { return nil }
        guard saved.stepText != nil else {
            return LocalizedStringResource(
                "park.done.parked.text",
                defaultValue: """
                We'll ask how it turned out. Over time, your own answers show how often worries turn out fine.
                """,
            )
        }
        // A step is always checked in three days, so within the week.
        let day = ParkDay.weekday(saved.checkBackAt, calendar: calendar)
        return LocalizedStringResource(
            "park.done.step.weekday",
            defaultValue: "It's in your next steps. On \(day) we'll ask how the worry turned out.",
        )
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "LooseningWorry", category: "Park")
}
