import Foundation
import Observation
import os

/// An answer on the check-back: how it turned out, or too soon to tell.
enum CheckBackAnswer: Equatable {
    case outcome(ParkOutcome)
    case tooSoon
}

/// "How did it turn out?": the worries due, oldest first, one at a time. After an answer the next one follows, and
/// Done stops at any point, leaving the rest waiting.
@Observable
@MainActor
final class CheckBackViewModel {
    /// The worry being asked about; `nil` once there are none left.
    private(set) var current: ParkedWorry?
    /// The answer picked for `current`, saved by `next` or `finish`.
    private(set) var answer: CheckBackAnswer?
    /// When to ask again, after "Too soon to tell".
    var again = ParkWait.inThreeDays
    /// Done was tapped, or the last worry answered.
    private(set) var isFinished = false
    private var queue: [ParkedWorry]
    /// Every parked worry, for the count of those that turned out fine.
    private let all: [ParkedWorry]

    /// - Parameters:
    ///   - due: The worries to ask about; asked oldest check-back first.
    ///   - all: Every parked worry, answered or not.
    init(due: [ParkedWorry], all: [ParkedWorry]) {
        var queue = due.sorted { $0.checkBackAt < $1.checkBackAt }
        current = queue.isEmpty ? nil : queue.removeFirst()
        self.queue = queue
        self.all = all
    }

    /// Whether another worry waits after this one.
    var hasNext: Bool {
        !queue.isEmpty
    }

    func pick(_ answer: CheckBackAnswer) {
        self.answer = answer
    }

    /// The line shown once an answer is picked.
    var reply: LocalizedStringResource? {
        switch answer {
        case .outcome(.turnedOutFine): fineReply
        case .outcome(.hardButCoped):
            LocalizedStringResource(
                "park.reply.coped",
                defaultValue: "You got through it. Worth remembering next time this worry shows up.",
            )
        case .outcome(.asBadAsFeared):
            LocalizedStringResource(
                "park.reply.asBadAsFeared",
                defaultValue: "That sounds hard. Thanks for checking back honestly.",
            )
        case .tooSoon:
            LocalizedStringResource("park.reply.tooSoon", defaultValue: "No problem. When should we ask again?")
        case nil: nil
        }
    }

    /// As bad as feared offers a kinder voice.
    var offersBeKind: Bool {
        answer == .outcome(.asBadAsFeared)
    }

    /// Saves the answer, then moves to the next worry due, or finishes after the last.
    func next(now: Date, calendar: Calendar, save: () throws -> Void) {
        apply(now: now, calendar: calendar, save: save)
        guard !queue.isEmpty else {
            current = nil
            isFinished = true
            return
        }
        current = queue.removeFirst()
        answer = nil
        again = .inThreeDays
    }

    /// Done: saves any answer picked and stops; the rest keep waiting.
    func finish(now: Date, calendar: Calendar, save: () throws -> Void) {
        apply(now: now, calendar: calendar, save: save)
        isFinished = true
    }

    private func apply(now: Date, calendar: Calendar, save: () throws -> Void) {
        guard let current, let answer else { return }
        switch answer {
        case let .outcome(outcome):
            current.answer(outcome, at: now)
        case .tooSoon:
            current.checkBackAt = again.checkBackDay(from: now, calendar: calendar)
        }
        do {
            try save()
        } catch {
            // The change stays in the context, which saves it with the next change that does save.
            Self.logger.error("Couldn't save a check-back: \(error)")
        }
    }

    /// "Noted.", and from three answers how many turned out fine, this one included.
    private var fineReply: LocalizedStringResource {
        let others = all.filter { $0 !== current }.compactMap(\.outcome)
        let answers = others + [ParkOutcome.turnedOutFine]
        guard answers.count >= 3 else {
            return LocalizedStringResource("park.reply.fine", defaultValue: "Noted.")
        }
        let fine = answers.count { $0 == .turnedOutFine }
        let total = answers.count
        return LocalizedStringResource(
            "park.reply.fine.count",
            defaultValue: "Noted. That's \(fine) of the \(total) worries you've parked that turned out fine.",
        )
    }

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "LooseningWorry", category: "Park")
}
