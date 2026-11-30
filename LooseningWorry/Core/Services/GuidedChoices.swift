import Foundation

/// Get curious's and Breathe's last choices, kept on this device and chosen again next time: Get curious Short with
/// voice at first, and Breathe 1 minute at 4·6 with voice.
struct GuidedChoices {
    let defaults: UserDefaults

    /// The app's: kept in the standard defaults.
    static var standard: GuidedChoices {
        GuidedChoices(defaults: .standard)
    }

    var curiousLength: SessionLength {
        get { defaults.string(forKey: Key.length).flatMap(SessionLength.init(rawValue:)) ?? .short }
        nonmutating set { defaults.set(newValue.rawValue, forKey: Key.length) }
    }

    private var silent: Bool {
        get { defaults.bool(forKey: Key.silent) }
        nonmutating set { defaults.set(newValue, forKey: Key.silent) }
    }

    var breatheMinutes: Int {
        get {
            let minutes = defaults.integer(forKey: Key.breatheMinutes)
            return BreathePlan.minuteOptions.contains(minutes) ? minutes : BreathePlan.minuteOptions[0]
        }
        nonmutating set { defaults.set(newValue, forKey: Key.breatheMinutes) }
    }

    var breathePace: BreathPace {
        get { defaults.string(forKey: Key.breathePace).flatMap(BreathPace.init(rawValue:)) ?? .steady46 }
        nonmutating set { defaults.set(newValue.rawValue, forKey: Key.breathePace) }
    }

    /// Whether `tool` was last chosen silent; each guided tool keeps its own.
    func silent(for tool: QuickTool) -> Bool {
        tool == .breathe ? defaults.bool(forKey: Key.breatheSilent) : silent
    }

    func setSilent(_ silent: Bool, for tool: QuickTool) {
        if tool == .breathe {
            defaults.set(silent, forKey: Key.breatheSilent)
        } else {
            self.silent = silent
        }
    }

    private enum Key {
        static let length = "curious.length"
        static let silent = "curious.silent"
        static let breatheMinutes = "breathe.minutes"
        static let breathePace = "breathe.pace"
        static let breatheSilent = "breathe.silent"
    }
}
