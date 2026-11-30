import Foundation
@testable import LooseningWorry
import SwiftData
import Testing

@MainActor
struct SessionStoreTests {
    private let container: ModelContainer
    private let start = Date(timeIntervalSince1970: 1_793_000_000)

    init() throws {
        container = try AppModelContainer.make(inMemory: true)
    }

    private var store: SessionStore {
        SessionStore(context: container.mainContext)
    }

    @Test
    func `a session is saved with its tool, when it started and how long it ran`() throws {
        try store.record(.breathe, startedAt: start, duration: .seconds(61.6), loop: nil, guided: nil)

        let session = try #require(try container.mainContext.fetch(FetchDescriptor<ToolSession>()).first)
        #expect(session.tool == .breathe)
        #expect(session.startedAt == start)
        #expect(session.durationSeconds == 62)
        #expect(session.outcome == nil)
        #expect(session.loop == nil)
    }

    @Test
    func `a Get curious session keeps its length, its mode and how far it got`() throws {
        let run = CuriousRun(length: .full, silent: true, stepsCompleted: 4)
        try store.record(.curious, startedAt: start, duration: .seconds(70), loop: nil, guided: .curious(run))

        let session = try #require(try ModelContext(container).fetch(FetchDescriptor<ToolSession>()).first)
        #expect(session.length == .full)
        #expect(session.silent)
        #expect(session.stepsCompleted == 4)
    }

    @Test
    func `a Breathe session keeps its length, pace, mode and how far it got`() throws {
        let run = BreatheRun(minutes: 3, pace: .gentle35, silent: true, breathsPlanned: 22, breathsCompleted: 9)
        try store.record(.breathe, startedAt: start, duration: .seconds(80), loop: nil, guided: .breathe(run))

        let session = try #require(try ModelContext(container).fetch(FetchDescriptor<ToolSession>()).first)
        #expect(session.minutes == 3)
        #expect(session.pace == .gentle35)
        #expect(session.silent)
        #expect(session.breathsPlanned == 22)
        #expect(session.breathsCompleted == 9)
    }

    @Test
    func `other tools have no length, and nothing for Get curious`() throws {
        try store.record(.breathe, startedAt: start, duration: .seconds(60), loop: nil, guided: nil)

        let session = try #require(try ModelContext(container).fetch(FetchDescriptor<ToolSession>()).first)
        #expect(session.length == nil)
        #expect(!session.silent)
        #expect(session.stepsCompleted == 0)
    }

    /// A run from the logger's "Nothing yet" brings a loop that isn't stored yet; saving the run stores it too, with
    /// the result the finish screen gives it.
    @Test
    func `a new loop belonging to a session is saved with it, and so is its result`() throws {
        let loop = Loop.sample(trigger: OptionChoice(.work, label: "Work"))
        let session = try store.record(
            .curious,
            startedAt: start,
            duration: .seconds(90),
            loop: loop,
            guided: nil,
        )
        loop.setResult(ToolOutcome.lighter.asResult)
        try store.setOutcome(.lighter, on: session)

        let saved = try ModelContext(container).fetch(FetchDescriptor<Loop>())
        #expect(saved.map(\.resultID) == ["outcome.lighter"])
        #expect(saved.first?.toolSessions?.count == 1)
    }

    @Test
    func `the feeling answered is saved with the session, and a changed answer replaces it`() throws {
        let session = try store.record(
            .curious,
            startedAt: start,
            duration: .seconds(90),
            loop: nil,
            guided: nil,
        )

        try store.setOutcome(.lighter, on: session)
        try store.setOutcome(.same, on: session)

        let saved = try #require(try container.mainContext.fetch(FetchDescriptor<ToolSession>()).first)
        #expect(saved.outcome == .same)
    }

    /// One per run, so a run left unanswered still counts toward the finish screen's total.
    @Test
    func `a tool's feelings are one per run of it, unanswered ones included`() throws {
        let first = try store.record(
            .curious,
            startedAt: start,
            duration: .seconds(90),
            loop: nil,
            guided: nil,
        )
        try store.setOutcome(.lighter, on: first)
        try store.record(.curious, startedAt: start, duration: .seconds(90), loop: nil, guided: nil)
        let breathe = try store.record(
            .breathe,
            startedAt: start,
            duration: .seconds(60),
            loop: nil,
            guided: nil,
        )
        try store.setOutcome(.heavier, on: breathe)
        let last = try store.record(
            .curious,
            startedAt: start,
            duration: .seconds(90),
            loop: nil,
            guided: nil,
        )
        try store.setOutcome(.same, on: last)

        let outcomes = try store.outcomes(for: .curious)
        #expect(outcomes.count == 3)
        #expect(outcomes.compactMap(\.self).sorted { $0.rawValue < $1.rawValue } == [.lighter, .same])
    }

    /// A tool started from Nice catch belongs to the loop just logged.
    @Test
    func `a session can belong to a loop`() throws {
        let loop = Loop(
            trigger: OptionChoice(.work, label: "Work"),
            behavior: OptionChoice(.overthought, label: "Overthought it"),
            result: OptionChoice(.moreWorry, label: "More worry"),
        )
        container.mainContext.insert(loop)

        try store.record(.curious, startedAt: start, duration: .seconds(90), loop: loop, guided: nil)

        #expect(loop.toolSessions?.count == 1)
    }
}
