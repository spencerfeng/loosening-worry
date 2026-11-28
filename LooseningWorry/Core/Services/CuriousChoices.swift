import Foundation

/// Get curious's last length and mode, kept on this device and chosen again next time: Short with voice at first.
struct CuriousChoices {
    let defaults: UserDefaults

    /// The app's: kept in the standard defaults.
    static var standard: CuriousChoices {
        CuriousChoices(defaults: .standard)
    }

    var length: SessionLength {
        get { defaults.string(forKey: Key.length).flatMap(SessionLength.init(rawValue:)) ?? .short }
        nonmutating set { defaults.set(newValue.rawValue, forKey: Key.length) }
    }

    var silent: Bool {
        get { defaults.bool(forKey: Key.silent) }
        nonmutating set { defaults.set(newValue, forKey: Key.silent) }
    }

    private enum Key {
        static let length = "curious.length"
        static let silent = "curious.silent"
    }
}
