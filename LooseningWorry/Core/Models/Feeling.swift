import Foundation

/// One of the check-in's words for a feeling. The list is fixed, six for each level, and the person can't add to it,
/// hide or reword it.
///
/// The raw value is what a check-in stores, so it never changes once released.
enum Feeling: String, CaseIterable, Sendable {
    case angry = "feeling.angry"
    case anxious = "feeling.anxious"
    case ashamed = "feeling.ashamed"
    case calm = "feeling.calm"
    case confident = "feeling.confident"
    case content = "feeling.content"
    case drained = "feeling.drained"
    case excited = "feeling.excited"
    case frustrated = "feeling.frustrated"
    case grateful = "feeling.grateful"
    case guilty = "feeling.guilty"
    case happy = "feeling.happy"
    case hopeful = "feeling.hopeful"
    case hopeless = "feeling.hopeless"
    case indifferent = "feeling.indifferent"
    case joyful = "feeling.joyful"
    case lonely = "feeling.lonely"
    case overwhelmed = "feeling.overwhelmed"
    case peaceful = "feeling.peaceful"
    case proud = "feeling.proud"
    case relieved = "feeling.relieved"
    case sad = "feeling.sad"
    case stressed = "feeling.stressed"
    case worried = "feeling.worried"

    /// The six words the sheet offers after `pleasantness`, in the order shown.
    static func words(for pleasantness: Pleasantness) -> [Feeling] {
        switch pleasantness {
        case .veryUnpleasant: [.anxious, .overwhelmed, .hopeless, .lonely, .ashamed, .angry]
        case .unpleasant: [.worried, .stressed, .frustrated, .drained, .sad, .guilty]
        case .neutral: [.calm, .content, .indifferent, .drained, .peaceful, .relieved]
        case .pleasant: [.content, .calm, .relieved, .hopeful, .grateful, .peaceful]
        case .veryPleasant: [.happy, .joyful, .grateful, .proud, .excited, .confident]
        }
    }

    /// The word as the check-in shows it, translated. The catalog key is spelled out so the compiler can extract it.
    var label: LocalizedStringResource {
        switch self {
        case .angry: LocalizedStringResource("feeling.angry", defaultValue: "Angry")
        case .anxious: LocalizedStringResource("feeling.anxious", defaultValue: "Anxious")
        case .ashamed: LocalizedStringResource("feeling.ashamed", defaultValue: "Ashamed")
        case .calm: LocalizedStringResource("feeling.calm", defaultValue: "Calm")
        case .confident: LocalizedStringResource("feeling.confident", defaultValue: "Confident")
        case .content: LocalizedStringResource("feeling.content", defaultValue: "Content")
        case .drained: LocalizedStringResource("feeling.drained", defaultValue: "Drained")
        case .excited: LocalizedStringResource("feeling.excited", defaultValue: "Excited")
        case .frustrated: LocalizedStringResource("feeling.frustrated", defaultValue: "Frustrated")
        case .grateful: LocalizedStringResource("feeling.grateful", defaultValue: "Grateful")
        case .guilty: LocalizedStringResource("feeling.guilty", defaultValue: "Guilty")
        case .happy: LocalizedStringResource("feeling.happy", defaultValue: "Happy")
        case .hopeful: LocalizedStringResource("feeling.hopeful", defaultValue: "Hopeful")
        case .hopeless: LocalizedStringResource("feeling.hopeless", defaultValue: "Hopeless")
        case .indifferent: LocalizedStringResource("feeling.indifferent", defaultValue: "Indifferent")
        case .joyful: LocalizedStringResource("feeling.joyful", defaultValue: "Joyful")
        case .lonely: LocalizedStringResource("feeling.lonely", defaultValue: "Lonely")
        case .overwhelmed: LocalizedStringResource("feeling.overwhelmed", defaultValue: "Overwhelmed")
        case .peaceful: LocalizedStringResource("feeling.peaceful", defaultValue: "Peaceful")
        case .proud: LocalizedStringResource("feeling.proud", defaultValue: "Proud")
        case .relieved: LocalizedStringResource("feeling.relieved", defaultValue: "Relieved")
        case .sad: LocalizedStringResource("feeling.sad", defaultValue: "Sad")
        case .stressed: LocalizedStringResource("feeling.stressed", defaultValue: "Stressed")
        case .worried: LocalizedStringResource("feeling.worried", defaultValue: "Worried")
        }
    }
}
