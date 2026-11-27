import SwiftUI

/// A tool's symbol in its own color on its tint (ADR 0001), as on the tool card, or in neutral gray, as on Home's Quick
/// tools (ADR 0008) and the check-in's tool rows. Decoration beside the tool's name, so VoiceOver skips it.
struct ToolBadge: View {
    enum Size {
        /// Over or beside just the name, as on Home's Quick tools and the check-in's tool rows.
        case tile
        /// Beside a name and a line about the tool, as on the tool card.
        case card

        fileprivate var side: CGFloat {
            switch self {
            case .tile: 36
            case .card: 40
            }
        }

        fileprivate var symbolSize: CGFloat {
            switch self {
            case .tile: 18
            case .card: 20
            }
        }
    }

    enum Style {
        /// The tool's own hue on its tint.
        case hue
        /// Gray on a gray tile, so a grid of every tool stays calm, as on Home.
        case neutral

        fileprivate func ink(for tool: QuickTool) -> Theme.ColorRole {
            switch self {
            case .hue: tool.ink
            case .neutral: .textSecondary
            }
        }

        fileprivate func tile(for tool: QuickTool) -> Theme.ColorRole {
            switch self {
            case .hue: tool.tint
            case .neutral: .surfaceSunken
            }
        }
    }

    let tool: QuickTool
    var size = Size.tile
    var style = Style.hue

    var body: some View {
        Image(systemName: tool.symbol)
            .font(.system(size: size.symbolSize, weight: .semibold))
            .foregroundStyle(.theme(style.ink(for: tool)))
            .frame(width: size.side, height: size.side)
            .background(.theme(style.tile(for: tool)), in: .rect(cornerRadius: 12))
            .accessibilityHidden(true)
    }
}
