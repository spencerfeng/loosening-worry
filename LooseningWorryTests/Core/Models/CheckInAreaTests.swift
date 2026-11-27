@testable import LooseningWorry
import Testing

struct CheckInAreaTests {
    /// The same eight for everyone; the specifics belong to a loop's triggers.
    @Test
    func `the check-in offers eight fixed areas of life`() {
        #expect(CheckInArea.allCases.map { String(localized: $0.label) } == [
            "Work", "Money", "Health", "Family", "Partner", "Friends", "Sleep", "News",
        ])
    }

    /// A check-in stores these, so none may change once released.
    @Test
    func `each area has a stable id`() {
        #expect(CheckInArea.allCases.map(\.rawValue) == [
            "area.work", "area.money", "area.health", "area.family", "area.partner", "area.friends", "area.sleep",
            "area.news",
        ])
    }
}
