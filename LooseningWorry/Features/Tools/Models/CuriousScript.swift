import Foundation

/// How long a Get curious session runs: Short, about 90 seconds, or Full, about 3 minutes.
enum SessionLength: String, Codable, CaseIterable {
    case short, full
}

/// One step of a Get curious session: a line the voice says, shown as its caption, then a pause.
struct CuriousStep {
    /// The line's number in the script, 1 to 9.
    let line: Int
    let caption: LocalizedStringResource
    /// The bundled clip that says the line, without its extension.
    let clip: String
    /// The quiet after the line, before the next step.
    let pause: Duration
}

/// Get curious's nine lines, in code so a script change ships with an update. Short uses five, Full all nine; the
/// pauses are starting values, tuned by listening.
enum CuriousScript {
    static func steps(for length: SessionLength) -> [CuriousStep] {
        lines.compactMap { line in
            let pause = length == .short ? line.shortPause : line.fullPause
            return pause.map {
                CuriousStep(
                    line: line.number,
                    caption: line.caption,
                    clip: String(format: "curious_%02d", line.number),
                    pause: .seconds($0),
                )
            }
        }
    }

    private struct Line {
        let number: Int
        let caption: LocalizedStringResource
        /// `nil` for a line Short leaves out.
        let shortPause: Int?
        let fullPause: Int
    }

    private static let lines = [
        Line(
            number: 1,
            caption: LocalizedStringResource(
                "tool.curious.line.1",
                defaultValue: "You noticed the worry. That's the hardest part.",
            ),
            shortPause: 4,
            fullPause: 6,
        ),
        Line(
            number: 2,
            caption: LocalizedStringResource(
                "tool.curious.line.2",
                defaultValue: "If you like, close your eyes and take one slow breath.",
            ),
            shortPause: nil,
            fullPause: 10,
        ),
        Line(
            number: 3,
            caption: LocalizedStringResource(
                "tool.curious.line.3",
                defaultValue: "Notice the feeling under the worry. Where is it in your body?",
            ),
            shortPause: 22,
            fullPause: 20,
        ),
        Line(
            number: 4,
            caption: LocalizedStringResource(
                "tool.curious.line.4",
                defaultValue: "How big is it? Where are its edges?",
            ),
            shortPause: nil,
            fullPause: 20,
        ),
        Line(
            number: 5,
            caption: LocalizedStringResource(
                "tool.curious.line.5",
                defaultValue: "Is it tight or loose? Warm or cool?",
            ),
            shortPause: 22,
            fullPause: 20,
        ),
        Line(
            number: 6,
            caption: LocalizedStringResource("tool.curious.line.6", defaultValue: "Is it moving, or staying still?"),
            shortPause: nil,
            fullPause: 20,
        ),
        Line(
            number: 7,
            caption: LocalizedStringResource(
                "tool.curious.line.7",
                defaultValue: "Let your breath soften around it. Does it shift at all?",
            ),
            shortPause: nil,
            fullPause: 20,
        ),
        Line(
            number: 8,
            caption: LocalizedStringResource(
                "tool.curious.line.8",
                defaultValue: "Quietly say to yourself: hmm, interesting.",
            ),
            shortPause: 12,
            fullPause: 12,
        ),
        Line(
            number: 9,
            caption: LocalizedStringResource(
                "tool.curious.line.9",
                defaultValue: "Whatever it's doing now is okay. You can let it be.",
            ),
            shortPause: 4,
            fullPause: 6,
        ),
    ]
}
