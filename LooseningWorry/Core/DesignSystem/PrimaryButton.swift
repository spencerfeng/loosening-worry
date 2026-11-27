import SwiftUI

/// The full-width accent button for a screen's main action.
struct PrimaryButton: View {
    /// How the button sits on its screen.
    enum Style {
        /// A full shadow, and gray while turned off, so it reads as not yet ready: the check-in, onboarding and the
        /// tools.
        case standard
        /// A lighter shadow, and the accent even while turned off: the logger's Save, pinned under each step.
        case pinned
    }

    let title: LocalizedStringResource
    var isEnabled = true
    var style = Style.standard
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.theme(.headline))
                .foregroundStyle(looksOff ? .theme(.textTertiary) : .theme(.textOnAccent))
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(looksOff ? .theme(.surfaceSunken) : .theme(.accent), in: .capsule)
                .shadow(color: .theme(.accentShadow).opacity(shadowOpacity), radius: 8, y: 6)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }

    private var looksOff: Bool {
        !isEnabled && style == .standard
    }

    private var shadowOpacity: Double {
        switch style {
        case .standard: isEnabled ? 1 : 0
        case .pinned: 0.3
        }
    }
}
