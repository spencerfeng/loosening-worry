/// Where one of the logger's steps stands.
enum StepProgress: Equatable {
    /// Answered, and not being asked.
    case answered
    /// Being asked for the first time.
    case current
    /// Answered, and opened again to change the answer, as from the logger's summary card.
    case reopened
    /// Not reached yet.
    case upcoming

    /// Whether this is the step being asked now.
    var isCurrent: Bool {
        self == .current || self == .reopened
    }
}
