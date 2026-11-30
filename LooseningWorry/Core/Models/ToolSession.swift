import Foundation
import SwiftData

/// In the order the tools are shown.
enum QuickTool: String, Codable, CaseIterable {
    case curious, breathe, noteIt, beKind
}

/// The answer to the finish screen's "How do you feel now?", compared to when the tool started.
enum ToolOutcome: String, Codable {
    case lighter, same, heavier
}

/// What a Get curious run saves beyond the other tools: how long, voice or silent, and how far it got.
struct CuriousRun: Equatable {
    let length: SessionLength
    let silent: Bool
    let stepsCompleted: Int
}

/// What a Breathe run saves beyond the other tools: its length and pace, voice or silent, and how far it got.
struct BreatheRun: Equatable {
    let minutes: Int
    let pace: BreathPace
    let silent: Bool
    let breathsPlanned: Int
    let breathsCompleted: Int
}

/// What a guided run saves beyond the other tools.
enum GuidedRun: Equatable {
    case curious(CuriousRun)
    case breathe(BreatheRun)
}

/// One run of a tool, with the answer from the finish screen.
@Model
final class ToolSession {
    /// The tool run, by `QuickTool` id. Kept as text so a run synced from a newer version with a tool this one doesn't
    /// know still loads. Empty only for runs saved before it existed, which belong to no tool.
    var toolID: String = ""
    var startedAt = Date.now
    var durationSeconds: Int = 0
    /// The answer to "How do you feel now?", by `ToolOutcome` id, or `nil` if the run went unanswered. Kept as text
    /// like `toolID`, so a run synced from a newer version with an answer this one doesn't know still loads.
    var outcomeID: String?
    /// The loop the run responds to: the one just logged, for a tool started from Nice catch, or the one the run saved,
    /// for a tool started from the logger's "Nothing yet".
    var loop: Loop?
    /// Get curious's length, by `SessionLength` id; `nil` for the other tools. Kept as text like `toolID`.
    var lengthID: String?
    /// Whether a Get curious or Breathe run ended in silent mode, with a vibration rather than the voice.
    var silent: Bool = false
    /// How many of Get curious's steps the run reached, to see whether people end early.
    var stepsCompleted: Int = 0
    /// Breathe's pace, by `BreathPace` id; `nil` for the other tools. Kept as text like `toolID`.
    var paceID: String?
    /// Breathe's length in minutes: 1, 3, 5 or 10.
    var minutes: Int = 1
    /// How many breaths Breathe's length holds at its pace.
    var breathsPlanned: Int = 0
    /// How many of them were breathed, to see whether people end early.
    var breathsCompleted: Int = 0

    init(tool: QuickTool) {
        toolID = tool.rawValue
    }

    /// The tool run, or `nil` for one this version doesn't know.
    var tool: QuickTool? {
        QuickTool(rawValue: toolID)
    }

    /// The answer to "How do you feel now?", or `nil` if the run went unanswered or the answer is one this version
    /// doesn't know.
    var outcome: ToolOutcome? {
        get { outcomeID.flatMap(ToolOutcome.init(rawValue:)) }
        set { outcomeID = newValue?.rawValue }
    }

    /// Get curious's length, or `nil` for another tool or a length this version doesn't know.
    var length: SessionLength? {
        get { lengthID.flatMap(SessionLength.init(rawValue:)) }
        set { lengthID = newValue?.rawValue }
    }

    /// Breathe's pace, or `nil` for another tool or a pace this version doesn't know.
    var pace: BreathPace? {
        get { paceID.flatMap(BreathPace.init(rawValue:)) }
        set { paceID = newValue?.rawValue }
    }

    /// A run of `tool` that started at `startedAt` and ran for `duration`, to the nearest second.
    convenience init(
        tool: QuickTool,
        startedAt: Date,
        duration: Duration,
        loop: Loop?,
        guided: GuidedRun? = nil,
    ) {
        self.init(tool: tool)
        self.startedAt = startedAt
        durationSeconds = Int((duration / .seconds(1)).rounded())
        self.loop = loop
        switch guided {
        case let .curious(curious):
            length = curious.length
            silent = curious.silent
            stepsCompleted = curious.stepsCompleted
        case let .breathe(breathe):
            minutes = breathe.minutes
            pace = breathe.pace
            silent = breathe.silent
            breathsPlanned = breathe.breathsPlanned
            breathsCompleted = breathe.breathsCompleted
        case nil:
            break
        }
    }
}
