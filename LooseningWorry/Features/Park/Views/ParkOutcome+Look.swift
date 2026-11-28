import Foundation

extension ParkOutcome {
    /// How an answer shows: its words on the check-back and as a pill, and its colors.
    struct Look {
        /// As the check-back offers it: "It turned out fine".
        let answer: LocalizedStringResource
        /// As a pill on the list and in the summary's legend: "Turned out fine".
        let short: LocalizedStringResource
        /// A dot or bar segment, a shape only: its words sit beside it.
        let fill: Theme.ColorRole
        /// The pill's text on its tint.
        let ink: Theme.ColorRole
        let tint: Theme.ColorRole
    }

    var look: Look {
        switch self {
        case .turnedOutFine:
            Look(
                answer: LocalizedStringResource("park.answer.fine", defaultValue: "It turned out fine"),
                short: LocalizedStringResource("park.outcome.fine", defaultValue: "Turned out fine"),
                fill: .greenFill,
                ink: .greenOnTint,
                tint: .greenTint,
            )
        case .hardButCoped:
            Look(
                answer: LocalizedStringResource("park.answer.coped", defaultValue: "It was hard, but I coped"),
                short: LocalizedStringResource("park.outcome.coped", defaultValue: "Hard, but coped"),
                fill: .amberFill,
                ink: .amberOnTint,
                tint: .amberTint,
            )
        case .asBadAsFeared:
            Look(
                answer: LocalizedStringResource("park.answer.asBad", defaultValue: "It was as bad as I feared"),
                short: LocalizedStringResource("park.outcome.asBad", defaultValue: "As bad as feared"),
                fill: .redFill,
                ink: .redOnTint,
                tint: .redTint,
            )
        }
    }
}
