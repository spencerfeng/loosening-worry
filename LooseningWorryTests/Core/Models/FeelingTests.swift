import Foundation
@testable import LooseningWorry
import Testing

struct FeelingTests {
    /// Six a level, so the sheet doesn't scroll at standard text sizes, chosen so each tool can be suggested: worry
    /// words lead to Get curious, Lonely, Ashamed, Sad and Guilty to Be kind, Angry and Frustrated to Note it, Drained
    /// to Breathe.
    @Test(arguments: [
        (Pleasantness.veryUnpleasant, ["Anxious", "Overwhelmed", "Hopeless", "Lonely", "Ashamed", "Angry"]),
        (.unpleasant, ["Worried", "Stressed", "Frustrated", "Drained", "Sad", "Guilty"]),
        (.neutral, ["Calm", "Content", "Indifferent", "Drained", "Peaceful", "Relieved"]),
        (.pleasant, ["Content", "Calm", "Relieved", "Hopeful", "Grateful", "Peaceful"]),
        (.veryPleasant, ["Happy", "Joyful", "Grateful", "Proud", "Excited", "Confident"]),
    ])
    func `each level offers its own six words`(pleasantness: Pleasantness, words: [String]) {
        #expect(Feeling.words(for: pleasantness).map { String(localized: $0.label) } == words)
    }

    @Test
    func `every word is offered on some level`() {
        let offered = Set(Pleasantness.allCases.flatMap(Feeling.words(for:)))

        #expect(offered == Set(Feeling.allCases))
    }

    /// A check-in stores these ids, so none may change once released.
    @Test
    func `each word has a stable id`() {
        #expect(Feeling.allCases.map(\.rawValue) == [
            "feeling.angry", "feeling.anxious", "feeling.ashamed", "feeling.calm", "feeling.confident",
            "feeling.content", "feeling.drained", "feeling.excited", "feeling.frustrated", "feeling.grateful",
            "feeling.guilty", "feeling.happy", "feeling.hopeful", "feeling.hopeless", "feeling.indifferent",
            "feeling.joyful", "feeling.lonely", "feeling.overwhelmed", "feeling.peaceful", "feeling.proud",
            "feeling.relieved", "feeling.sad", "feeling.stressed", "feeling.worried",
        ])
    }
}
