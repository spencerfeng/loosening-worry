import CoreGraphics
@testable import LooseningWorry
import SwiftUI
import Testing

/// Pins every colour role to its light and dark value from the design canvas (ADR 0001).
/// Changing a colour on purpose means changing the asset catalog and this table together.
struct ThemeColorTests {
    static let canvas: [Theme.ColorRole: (light: String, dark: String)] = [
        .background: ("F7F6F3", "141413"),
        .surface: ("FFFFFF", "242423"),
        .surfaceSunken: ("F2F0EC", "2E2D2B"),
        .surfaceInverse: ("1F1F1F", "3A3A38"),
        .textPrimary: ("1F1F1F", "F2F1EE"),
        .textSecondary: ("4A4744", "C9C6C0"),
        .textTertiary: ("6E6B66", "A3A09A"),
        .textOnAccent: ("FFFFFF", "FFFFFF"),
        .border: ("E6E3DE", "3A3936"),
        .borderSubtle: ("EFEDE9", "34332F"),
        .accent: ("5B7B67", "5F826C"),
        // Not in the canvas: the light sage in dark mode too, so small white text on it reaches 4.5:1 (ADR 0006).
        .accentFill: ("5B7B67", "5B7B67"),
        .accentText: ("46634F", "A9C7B4"),
        .accentPressed: ("34503F", "A9C7B4"),
        .accentTint: ("E7EDE8", "22302A"),
        .accentOnTint: ("24352B", "E6EEE8"),
        .accentSoft: ("7C9A86", "93B19D"),
        .accentWash: ("F1F4F1", "1C2620"),
        .accentBorder: ("CCDACF", "34483C"),
        .accentShadow: ("5B7B67", "5B7B67"),
        .accentOutline: ("AFC3B5", "55705F"),
        .greenStrong: ("4F7A5E", "93B79F"),
        .greenTint: ("E9EFEA", "1F2B24"),
        .greenOnTint: ("3F5E49", "A3C2AD"),
        .greenFill: ("7FA38B", "7FA38B"),
        .amberStrong: ("8C6B3C", "CDAE7A"),
        .amberTint: ("F5EFE4", "2F2A21"),
        .amberOnTint: ("6E5534", "E5D3AF"),
        .amberFill: ("CFA868", "CDAE7A"),
        .redStrong: ("A2675D", "CFA198"),
        .redTint: ("F3E9E6", "2F2422"),
        .redOnTint: ("74463F", "D8ADA5"),
        // Chart fills for Insights' "What sets you off" (ADR 0007).
        .redFill: ("B5776C", "CFA198"),
        .grayFill: ("C9C5BE", "6B6862"),
        .violetStrong: ("635B7D", "B9B1CC"),
        .violetTint: ("EEECF2", "2A2733"),
        .violetOnTint: ("57506F", "B9B1CC"),
        .violetFill: ("7E7596", "9C93B5"),
        // The check-in's five level dots, awful to great (ADR 0010).
        .levelAwfulFill: ("57506F", "B9B1CC"),
        .levelBadFill: ("7E7596", "9C93B5"),
        .levelOkayFill: ("A3A09A", "8A8680"),
        .levelGoodFill: ("B08A4E", "CDA86B"),
        .levelGreatFill: ("8A6A3C", "D6BD8F"),
        // Get curious's stage (ADR 0011). The soft fill and the card are the canvas's
        // translucent ink and white laid over the stage, made opaque.
        .stage: ("E6ECE7", "18201B"),
        .stageInk: ("1F2A23", "E8EEE9"),
        .stageInkSecondary: ("4E5E53", "A9B8AE"),
        .stageSoft: ("D8DED9", "2D3430"),
        .stageCard: ("F8FAF8", "262D29"),
        .stageIlloOuter: ("CFDCD2", "2B3A30"),
        .stageIlloInner: ("7FA38B", "5F826C"),
        .stageRing: ("D9B98A", "D9B98A"),
    ]

    @Test
    func `every role is pinned`() {
        let unpinned = Theme.ColorRole.allCases.filter { Self.canvas[$0] == nil }
        #expect(unpinned.isEmpty, "Add these roles to the canvas table: \(unpinned)")
    }

    @Test(arguments: Array(canvas.keys))
    func `role matches canvas in light and dark`(role: Theme.ColorRole) throws {
        let expected = try #require(Self.canvas[role])
        #expect(hex(of: role, in: .light) == expected.light)
        #expect(hex(of: role, in: .dark) == expected.dark)
    }

    private func hex(of role: Theme.ColorRole, in scheme: ColorScheme) -> String? {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        let resolved = Color(theme: role).resolve(in: environment)
        guard
            let srgb = CGColorSpace(name: CGColorSpace.sRGB),
            let components = resolved.cgColor.converted(to: srgb, intent: .defaultIntent, options: nil)?.components,
            components.count >= 3
        else { return nil }
        return components.prefix(3)
            .map { String(format: "%02X", Int(($0 * 255).rounded())) }
            .joined()
    }
}
