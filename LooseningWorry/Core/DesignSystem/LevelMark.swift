import SwiftUI

/// A level's dot, growing toward each end of the scale: mauve below okay, gray at it, ochre above. Decoration beside
/// the level's name, so VoiceOver skips it.
struct LevelMark: View {
    enum Size {
        /// On the check-in sheet's level buttons.
        case regular
        /// On Home's check-in card.
        case small

        /// The dot's diameter at each end of the scale, next to okay, and at okay.
        fileprivate var diameters: (end: CGFloat, near: CGFloat, middle: CGFloat) {
            switch self {
            case .regular: (end: 24, near: 17, middle: 11)
            case .small: (end: 20, near: 14, middle: 9)
            }
        }
    }

    let level: Pleasantness
    var size = Size.regular

    var body: some View {
        Circle()
            .fill(.theme(color))
            .frame(width: diameter, height: diameter)
            .accessibilityHidden(true)
    }

    private var diameter: CGFloat {
        switch level {
        case .veryUnpleasant, .veryPleasant: size.diameters.end
        case .unpleasant, .pleasant: size.diameters.near
        case .neutral: size.diameters.middle
        }
    }

    private var color: Theme.ColorRole {
        switch level {
        case .veryUnpleasant: .levelAwfulFill
        case .unpleasant: .levelBadFill
        case .neutral: .levelOkayFill
        case .pleasant: .levelGoodFill
        case .veryPleasant: .levelGreatFill
        }
    }
}
