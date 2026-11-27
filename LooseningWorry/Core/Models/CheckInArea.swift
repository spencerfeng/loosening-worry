import Foundation

/// What a check-in is about: one of eight fixed areas of life, the same for everyone. The specifics belong to a loop's
/// triggers in the logger, so the person can't add to these, hide or reword them.
///
/// The raw value is what a check-in stores, so it never changes once released.
enum CheckInArea: String, CaseIterable, Sendable {
    case work = "area.work"
    case money = "area.money"
    case health = "area.health"
    case family = "area.family"
    case partner = "area.partner"
    case friends = "area.friends"
    case sleep = "area.sleep"
    case news = "area.news"

    /// The area as the check-in shows it, translated. The catalog key is spelled out so the compiler can extract it.
    var label: LocalizedStringResource {
        switch self {
        case .work: LocalizedStringResource("area.work", defaultValue: "Work")
        case .money: LocalizedStringResource("area.money", defaultValue: "Money")
        case .health: LocalizedStringResource("area.health", defaultValue: "Health")
        case .family: LocalizedStringResource("area.family", defaultValue: "Family")
        case .partner: LocalizedStringResource("area.partner", defaultValue: "Partner")
        case .friends: LocalizedStringResource("area.friends", defaultValue: "Friends")
        case .sleep: LocalizedStringResource("area.sleep", defaultValue: "Sleep")
        case .news: LocalizedStringResource("area.news", defaultValue: "News")
        }
    }
}
