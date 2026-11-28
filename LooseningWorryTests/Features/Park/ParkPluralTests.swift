import Foundation
@testable import LooseningWorry
import Testing

/// Counts in Park's sentences take their plural from the catalog, as AGENTS.md asks, so every language can supply its
/// own forms. English never shows these singulars, but only the catalog can supply them.
struct ParkPluralTests {
    @Test
    func `the check-back notification's count has a singular`() {
        let count = 1
        let title = String(
            localized: "reminder.checkBacks.title",
            defaultValue: "\(count) parked worries to check back on",
        )

        #expect(title == "1 parked worry to check back on")
    }

    @Test
    func `the turned-out-fine reply's total has a singular`() {
        let (fine, total) = (1, 1)
        let reply = String(localized: LocalizedStringResource(
            "park.reply.fine.count",
            defaultValue: "Noted. That's \(fine) of the \(total) worries you've parked that turned out fine.",
        ))

        #expect(reply == "Noted. That's 1 of the 1 worry you've parked that turned out fine.")
    }
}
