import Foundation
@testable import LooseningWorry
import Testing

struct PleasantnessTests {
    @Test
    func `the sheet offers five levels, awful to great`() {
        #expect(Pleasantness.allCases.map { String(localized: $0.label) } == ["Awful", "Bad", "Okay", "Good", "Great"])
    }

    /// VoiceOver reads each level by what it means, as the design names it.
    @Test
    func `each level has a spoken name`() {
        #expect(Pleasantness.allCases.map { String(localized: $0.spokenName) } == [
            "Very unpleasant", "Unpleasant", "Neutral", "Pleasant", "Very pleasant",
        ])
    }

    @Test
    func `the two levels below okay are unpleasant, the two above pleasant`() {
        #expect(Pleasantness.allCases.map(\.side) == [.unpleasant, .unpleasant, .neutral, .pleasant, .pleasant])
    }

    /// A check-in stores these, so none may change once released.
    @Test
    func `each level has a stable id`() {
        #expect(Pleasantness.allCases.map(\.rawValue) == [
            "veryUnpleasant", "unpleasant", "neutral", "pleasant", "veryPleasant",
        ])
    }
}
