import Foundation
@testable import LooseningWorry
import SwiftData
import Testing

struct ParkedWorryPersistenceTests {
    let container: ModelContainer

    init() throws {
        container = try AppModelContainer.make(inMemory: true)
    }

    private static func loop() -> Loop {
        Loop(
            trigger: OptionChoice(.tryingToSleep, label: "Trying to sleep"),
            behavior: OptionChoice(.overthought, label: "Overthought it"),
            result: OptionChoice(.moreWorry, label: "More worry"),
        )
    }

    @Test
    func `a parked worry reads back with its words, its check-back day, its step and its loop`() throws {
        let checkBackAt = Date(timeIntervalSince1970: 1_800_000_000)
        let loop = Self.loop()
        let worry = ParkedWorry(text: "I'll be exhausted for tomorrow's presentation", checkBackAt: checkBackAt)
        worry.stepText = "Run through the first two slides at lunch"
        worry.loop = loop
        let writer = ModelContext(container)
        writer.insert(loop)
        writer.insert(worry)
        try writer.save()

        let fetched = try #require(try ModelContext(container).fetch(FetchDescriptor<ParkedWorry>()).first)

        #expect(fetched.text == "I'll be exhausted for tomorrow's presentation")
        #expect(fetched.checkBackAt == checkBackAt)
        #expect(fetched.stepText == "Run through the first two slides at lunch")
        #expect(fetched.outcome == nil)
        #expect(fetched.loop?.behaviorLabel == "Overthought it")
    }

    @Test(arguments: ParkOutcome.allCases)
    func `an answer reads back with when it was given`(outcome: ParkOutcome) throws {
        let answeredAt = Date(timeIntervalSince1970: 1_800_100_000)
        let worry = ParkedWorry(text: "My friend is upset with me", checkBackAt: .now)
        worry.answer(outcome, at: answeredAt)
        let writer = ModelContext(container)
        writer.insert(worry)
        try writer.save()

        let fetched = try #require(try ModelContext(container).fetch(FetchDescriptor<ParkedWorry>()).first)

        #expect(fetched.outcome == outcome)
        #expect(fetched.answeredAt == answeredAt)
    }

    /// An answer synced from a newer version reads as waiting rather than failing to load.
    @Test
    func `an answer this version doesn't know reads as none`() {
        let worry = ParkedWorry(text: "My friend is upset with me", checkBackAt: .now)

        worry.outcomeID = "addedLater"

        #expect(worry.outcome == nil)
    }

    @Test
    func `deleting a loop keeps the worries parked from it`() throws {
        let loop = Self.loop()
        let worry = ParkedWorry(text: "I'll be exhausted", checkBackAt: .now)
        worry.loop = loop
        let context = ModelContext(container)
        context.insert(loop)
        context.insert(worry)
        try context.save()

        context.delete(loop)
        try context.save()

        let fetched = try #require(try ModelContext(container).fetch(FetchDescriptor<ParkedWorry>()).first)
        #expect(fetched.loop == nil)
    }
}
