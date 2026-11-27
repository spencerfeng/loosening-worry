import Foundation

/// How a feeling is overall, the check-in's first question: five levels, awful to great.
///
/// The raw value is what a check-in stores, so it never changes once released.
enum Pleasantness: String, CaseIterable, Codable, Sendable {
    case veryUnpleasant
    case unpleasant
    case neutral
    case pleasant
    case veryPleasant

    /// Which side of okay a level is on.
    enum Side {
        case unpleasant, neutral, pleasant
    }

    var side: Side {
        switch self {
        case .veryUnpleasant, .unpleasant: .unpleasant
        case .neutral: .neutral
        case .pleasant, .veryPleasant: .pleasant
        }
    }

    /// Whether the level is below okay.
    var isUnpleasant: Bool {
        side == .unpleasant
    }

    /// The level as the check-in shows it, translated.
    var label: LocalizedStringResource {
        switch self {
        case .veryUnpleasant: LocalizedStringResource("pleasantness.awful", defaultValue: "Awful")
        case .unpleasant: LocalizedStringResource("pleasantness.bad", defaultValue: "Bad")
        case .neutral: LocalizedStringResource("pleasantness.okay", defaultValue: "Okay")
        case .pleasant: LocalizedStringResource("pleasantness.good", defaultValue: "Good")
        case .veryPleasant: LocalizedStringResource("pleasantness.great", defaultValue: "Great")
        }
    }

    /// What VoiceOver reads for the level: what it means rather than its short name, as the design names it.
    var spokenName: LocalizedStringResource {
        switch self {
        case .veryUnpleasant:
            LocalizedStringResource("pleasantness.spoken.veryUnpleasant", defaultValue: "Very unpleasant")
        case .unpleasant: LocalizedStringResource("pleasantness.spoken.unpleasant", defaultValue: "Unpleasant")
        case .neutral: LocalizedStringResource("pleasantness.spoken.neutral", defaultValue: "Neutral")
        case .pleasant: LocalizedStringResource("pleasantness.spoken.pleasant", defaultValue: "Pleasant")
        case .veryPleasant: LocalizedStringResource("pleasantness.spoken.veryPleasant", defaultValue: "Very pleasant")
        }
    }
}
