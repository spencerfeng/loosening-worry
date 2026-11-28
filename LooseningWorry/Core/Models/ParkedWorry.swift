import Foundation
import SwiftData

/// How a parked worry turned out, the check-back's answer. "Too soon to tell" isn't one: it moves the check-back.
///
/// The raw value is what a worry stores, so it never changes once released.
enum ParkOutcome: String, CaseIterable, Sendable {
    case turnedOutFine = "park.turnedOutFine"
    case hardButCoped = "park.hardButCoped"
    case asBadAsFeared = "park.asBadAsFeared"
}

/// A worry the person set down, parked until a day or turned into one small step, to be asked later how it turned
/// out. A step and its worry live on one record.
@Model
final class ParkedWorry {
    var createdAt = Date.now
    /// The worry, in one sentence.
    var text: String = ""
    /// When to ask how it turned out; moved by "Too soon to tell".
    var checkBackAt = Date.now
    /// The answer, by `ParkOutcome` id; `nil` while it waits. Kept as text so an answer synced from a newer version
    /// still loads.
    var outcomeID: String?
    var answeredAt: Date?
    /// Set when the person chose a step rather than parking it.
    var stepText: String?
    var stepDoneAt: Date?
    /// The loop it was parked from, on Nice catch; `nil` when opened as a tool.
    var loop: Loop?

    init(text: String, checkBackAt: Date) {
        self.text = text
        self.checkBackAt = checkBackAt
    }

    /// How it turned out, or `nil` while waiting or for an answer this version doesn't know.
    var outcome: ParkOutcome? {
        outcomeID.flatMap(ParkOutcome.init(rawValue:))
    }

    func answer(_ outcome: ParkOutcome, at time: Date) {
        outcomeID = outcome.rawValue
        answeredAt = time
    }

    /// Ticks the step off, or opens it again, and saves through `save`. If that throws, the step goes back to how it
    /// was, so the screen never shows a tick that wasn't kept.
    func toggleStep(now: Date, save: () throws -> Void) throws {
        let was = stepDoneAt
        stepDoneAt = was == nil ? now : nil
        do {
            try save()
        } catch {
            stepDoneAt = was
            throw error
        }
    }
}
