import SwiftUI

enum Theme {
    /// The bundled Figtree weights. See ADR 0002.
    enum FontFace: String, CaseIterable, Sendable {
        case regular = "Figtree-Regular"
        case semiBold = "Figtree-SemiBold"
        case bold = "Figtree-Bold"
        case extraBold = "Figtree-ExtraBold"

        var postScriptName: String {
            rawValue
        }
    }
}

extension Theme {
    /// Semantic colour roles. Values live in the asset catalog with light and dark appearances (ADR 0001).
    enum ColorRole: CaseIterable, Sendable {
        // Neutrals
        case background, surface, surfaceSunken, surfaceInverse
        case textPrimary, textSecondary, textTertiary, textOnAccent
        case border, borderSubtle
        // Accent
        case accent, accentText, accentPressed, accentTint
        /// The lighter end of accent gradients, such as the logger's progress segments.
        case accentSoft
        /// Fills and outlines the current row of a list, paler than `accentTint`.
        case accentWash, accentBorder
        /// Tints the soft shadows under accent elements; the same sage in light and dark, used at low opacity.
        case accentShadow
        /// The dashed outline of an accent action that adds something, such as "+ Add your own".
        case accentOutline
        /// Accent fills that carry small white text, such as the button on Home's Log banner. Darker than `accent` in
        /// dark mode,
        /// where `accent` is too light for small white text (ADR 0006).
        case accentFill
        /// Text on `accentTint`, such as Home's banner: a near-black sage in light, a pale one in dark (ADR 0008).
        case accentOnTint
        // Hues, named by colour, not by the tool that uses them
        case greenStrong, greenTint, greenOnTint
        case amberStrong, amberTint, amberOnTint
        case redStrong, redTint, redOnTint
        case violetStrong, violetTint, violetOnTint
        /// Brighter fills for charts and rings, which carry no text; `Strong` stays darker for icons and text
        /// (ADR 0005).
        case greenFill, amberFill
        /// The check-in's unpleasant side and the course's progress, which carry no text or carry `background` as their
        /// ink (ADR 0006, 0008). Lighter than `violetStrong` in light mode, darker in dark.
        case violetFill
        /// Shapes for what a habit gave and when it was noticed: the old habit's share of Insights' bars and Nice
        /// catch's no-better dots in red, and gray for afterwards or an unclear result (ADR 0007).
        case redFill, grayFill
        /// The check-in's five level dots, awful to great: mauve below okay, gray at it, ochre above, each growing
        /// toward
        /// its end of the scale. Shapes only, with no text on them (ADR 0010).
        case levelAwfulFill, levelBadFill, levelOkayFill, levelGoodFill, levelGreatFill
        /// Get curious's calm full-screen stage, a sage ground with its own inks; `stageSoft` is the quiet fill of its
        /// round buttons and unpicked choices, `stageCard` its cards, and the three illustration colors carry no text
        /// (ADR 0011).
        case stage, stageInk, stageInkSecondary, stageSoft, stageCard
        case stageIlloOuter, stageIlloInner, stageRing

        var resource: ColorResource {
            switch self {
            case .background: .background
            case .surface: .surface
            case .surfaceSunken: .surfaceSunken
            case .surfaceInverse: .surfaceInverse
            case .textPrimary: .textPrimary
            case .textSecondary: .textSecondary
            case .textTertiary: .textTertiary
            case .textOnAccent: .textOnAccent
            case .border: .border
            case .borderSubtle: .borderSubtle
            case .accent: .accent
            case .accentText: .accentText
            case .accentPressed: .accentPressed
            case .accentTint: .accentTint
            case .accentSoft: .accentSoft
            case .accentWash: .accentWash
            case .accentBorder: .accentBorder
            case .accentShadow: .accentShadow
            case .accentOutline: .accentOutline
            case .accentFill: .accentFill
            case .accentOnTint: .accentOnTint
            case .greenStrong: .greenStrong
            case .greenTint: .greenTint
            case .greenOnTint: .greenOnTint
            case .amberStrong: .amberStrong
            case .amberTint: .amberTint
            case .amberOnTint: .amberOnTint
            case .redStrong: .redStrong
            case .redTint: .redTint
            case .redOnTint: .redOnTint
            case .violetStrong: .violetStrong
            case .violetTint: .violetTint
            case .violetOnTint: .violetOnTint
            case .greenFill: .greenFill
            case .amberFill: .amberFill
            case .violetFill: .violetFill
            case .redFill: .redFill
            case .grayFill: .grayFill
            case .levelAwfulFill: .levelAwfulFill
            case .levelBadFill: .levelBadFill
            case .levelOkayFill: .levelOkayFill
            case .levelGoodFill: .levelGoodFill
            case .levelGreatFill: .levelGreatFill
            case .stage: .stage
            case .stageInk: .stageInk
            case .stageInkSecondary: .stageInkSecondary
            case .stageSoft: .stageSoft
            case .stageCard: .stageCard
            case .stageIlloOuter: .stageIlloOuter
            case .stageIlloInner: .stageIlloInner
            case .stageRing: .stageRing
            }
        }
    }
}

extension Color {
    init(theme role: Theme.ColorRole) {
        self.init(role.resource)
    }
}

extension Theme {
    /// The vertical rhythm of a page built as a list of sections: a wide gap between sections and tighter ones inside
    /// them, so related things read as a group (ADR 0009). A card that stands alone, with its title inside, is a
    /// section of its own; cards under one heading are items.
    enum Spacing {
        /// Between a page's sections, such as Home's banner, "For you today" and "Quick tools", or Insights' cards.
        static let section: CGFloat = 28
        /// Between the cards or tiles inside one section, or the parts of one block, such as a title and its switch.
        static let item: CGFloat = 12
        /// Between a section's heading and its first card, or a card and a note about it.
        static let heading: CGFloat = 8
    }
}

extension Theme {
    struct TextMetrics: Equatable, Sendable {
        let face: FontFace
        /// Point size at the default Dynamic Type setting.
        let size: CGFloat
        let scalesWith: Font.TextStyle
    }

    /// The type scale (ADR 0002). Each style is named after, and scales with, the system style of the same name.
    enum TextStyle: CaseIterable, Sendable {
        case largeTitle, title, title2, title3, headline, body, callout, subheadline, footnote, caption, caption2

        var metrics: TextMetrics {
            switch self {
            case .largeTitle: TextMetrics(face: .extraBold, size: 48, scalesWith: .largeTitle)
            case .title: TextMetrics(face: .extraBold, size: 28, scalesWith: .title)
            case .title2: TextMetrics(face: .extraBold, size: 24, scalesWith: .title2)
            case .title3: TextMetrics(face: .bold, size: 20, scalesWith: .title3)
            case .headline: TextMetrics(face: .bold, size: 17, scalesWith: .headline)
            case .body: TextMetrics(face: .regular, size: 16, scalesWith: .body)
            case .callout: TextMetrics(face: .bold, size: 15, scalesWith: .callout)
            case .subheadline: TextMetrics(face: .bold, size: 14, scalesWith: .subheadline)
            case .footnote: TextMetrics(face: .semiBold, size: 13, scalesWith: .footnote)
            case .caption: TextMetrics(face: .regular, size: 13, scalesWith: .caption)
            case .caption2: TextMetrics(face: .semiBold, size: 11, scalesWith: .caption2)
            }
        }
    }
}

extension Font {
    static func theme(_ style: Theme.TextStyle) -> Font {
        let metrics = style.metrics
        return .custom(metrics.face.postScriptName, size: metrics.size, relativeTo: metrics.scalesWith)
    }
}

extension ShapeStyle where Self == Color {
    static func theme(_ role: Theme.ColorRole) -> Color {
        Color(theme: role)
    }
}
