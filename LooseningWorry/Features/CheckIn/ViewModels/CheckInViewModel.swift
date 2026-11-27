import Foundation
import Observation
import os

/// One check-in, on a single sheet: how it feels, then any words for it and the areas it's about, then Done, after
/// which the same sheet says it's checked in and offers what to try.
@Observable
@MainActor
final class CheckInViewModel {
    /// How it feels, once picked.
    private(set) var pleasantness: Pleasantness?
    /// The words picked, in the order they were picked.
    private(set) var feelings: [Feeling] = []
    /// The areas it's about, in the order they were picked.
    private(set) var areas: [CheckInArea] = []
    /// The last try at saving failed; the sheet says so, and Done tries again.
    private(set) var saveFailed = false
    /// What the sheet offers once the check-in is saved; `nil` until then.
    private(set) var suggestion: CheckInSuggestion?

    /// Starts at `level`, as when opened from a level on Home, or with none picked.
    init(startingAt level: Pleasantness? = nil) {
        pleasantness = level
    }

    /// Whether Done can save: once a level is picked.
    var canFinish: Bool {
        pleasantness != nil
    }

    /// The words offered for how it feels. Empty until a level is picked.
    var words: [Feeling] {
        pleasantness.map(Feeling.words(for:)) ?? []
    }

    /// The chips once checked in: how it felt, then each word and area in the order picked.
    var summary: [String] {
        (pleasantness.map { [Self.feeling($0)] } ?? []).map { String(localized: $0) }
            + feelings.map { String(localized: $0.label) }
            + areas.map { String(localized: $0.label) }
    }

    /// The line under the chips, once a level is picked.
    var closingLine: LocalizedStringResource? {
        switch pleasantness?.side {
        case .unpleasant:
            LocalizedStringResource(
                "checkIn.checkedIn.unpleasant",
                defaultValue: "Thanks for noticing. If you want, try one of these for a minute.",
            )
        case .neutral:
            LocalizedStringResource(
                "checkIn.checkedIn.neutral",
                defaultValue: "Noted. Checking in when things are just okay helps you see the pattern too.",
            )
        case .pleasant:
            LocalizedStringResource(
                "checkIn.checkedIn.pleasant",
                defaultValue: "Noted. It helps to notice the good moments as well.",
            )
        case nil: nil
        }
    }

    /// Picks how it feels; it can be changed until the check-in is saved. Another level offers other words, so the
    /// words picked go; the areas stay.
    func choose(_ pleasantness: Pleasantness) {
        guard suggestion == nil else { return }
        if pleasantness != self.pleasantness {
            feelings = []
        }
        self.pleasantness = pleasantness
    }

    /// Picks `feeling`, or unpicks it if it's already picked, until the check-in is saved.
    func toggle(_ feeling: Feeling) {
        guard suggestion == nil else { return }
        Self.toggle(feeling, in: &feelings)
    }

    /// Picks `area`, or unpicks it if it's already picked, until the check-in is saved.
    func toggle(_ area: CheckInArea) {
        guard suggestion == nil else { return }
        Self.toggle(area, in: &areas)
    }

    /// Done: saves the check-in through `store`, then offers what to try. If `store` throws, nothing changes but
    /// `saveFailed`, so Done can try again. Once saved, it does nothing.
    func finish(_ store: (CheckIn) throws -> Void) {
        guard suggestion == nil, let pleasantness else { return }
        let answer = CheckInAnswer(pleasantness: pleasantness, feelings: feelings, areas: areas)
        do {
            try store(CheckIn(answer))
        } catch {
            Self.logger.error("Couldn't save a check-in: \(error)")
            saveFailed = true
            return
        }
        saveFailed = false
        suggestion = CheckInSuggestion(for: answer)
    }

    /// "Feeling bad": the level as the chips name it. Each is written out so translators get the whole phrase.
    private static func feeling(_ pleasantness: Pleasantness) -> LocalizedStringResource {
        switch pleasantness {
        case .veryUnpleasant: LocalizedStringResource("checkIn.summary.awful", defaultValue: "Feeling awful")
        case .unpleasant: LocalizedStringResource("checkIn.summary.bad", defaultValue: "Feeling bad")
        case .neutral: LocalizedStringResource("checkIn.summary.okay", defaultValue: "Feeling okay")
        case .pleasant: LocalizedStringResource("checkIn.summary.good", defaultValue: "Feeling good")
        case .veryPleasant: LocalizedStringResource("checkIn.summary.great", defaultValue: "Feeling great")
        }
    }

    private static func toggle<Item: Equatable>(_ item: Item, in picked: inout [Item]) {
        if let index = picked.firstIndex(of: item) {
            picked.remove(at: index)
        } else {
            picked.append(item)
        }
    }

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "LooseningWorry", category: "CheckIn")
}
