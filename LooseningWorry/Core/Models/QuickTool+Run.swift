import Foundation

/// How a tool sets its pace, which decides its timer and what the shell shows.
enum ToolPacing {
    /// Paced by the person's own taps: the first one starts the time, shown in the header, and the length is a target
    /// the run carries on past until End.
    case counted
    /// Played as a guided session, chosen on a start screen first: Get curious's steps, each a line and a pause, or
    /// Breathe's breaths. The run ends when the session does.
    case guided
    /// Paced by the person turning pages: no time is shown, and the run ends on Finish or End.
    case paged
}

extension QuickTool {
    var pacing: ToolPacing {
        switch self {
        case .curious, .breathe: .guided
        case .noteIt: .counted
        case .beKind: .paged
        }
    }

    /// How long a run is meant to last: Note it's target. A guided tool's length is chosen on its start screen, and a
    /// paged tool has none.
    var length: Duration? {
        self == .noteIt ? .seconds(90) : nil
    }
}

/// A tool opens full screen by itself, so it's the item a cover presents.
extension QuickTool: Identifiable {
    var id: Self {
        self
    }
}
