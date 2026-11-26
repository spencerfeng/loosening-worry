@testable import LooseningWorry
import Testing

/// Pins the vertical rhythm to ADR 0009.
struct ThemeSpacingTests {
    @Test
    func `sections are 28 apart`() {
        #expect(Theme.Spacing.section == 28)
    }

    @Test
    func `cards inside a section are 12 apart`() {
        #expect(Theme.Spacing.item == 12)
    }

    @Test
    func `a heading sits 8 above its first card`() {
        #expect(Theme.Spacing.heading == 8)
    }

    @Test
    func `the gaps step down from section to item to heading`() {
        #expect(Theme.Spacing.section > Theme.Spacing.item)
        #expect(Theme.Spacing.item > Theme.Spacing.heading)
    }
}
