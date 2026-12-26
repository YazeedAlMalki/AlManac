import Foundation

/// Whether the privacy notice changed since this person last opened it, so
/// Settings can say so.
public enum PrivacyNotice {
    /// Raise by one in the change that alters what `docs/PRIVACY.md` says.
    public static let version = 1
    private static let key = "almanac.privacyNoticeSeen"

    /// At launch. Someone new has nothing to compare with, so there is no note.
    public static func recordFirstLaunch(in defaults: UserDefaults = .standard, version: Int = version) {
        if defaults.object(forKey: key) == nil { defaults.set(version, forKey: key) }
    }

    public static func hasChanged(in defaults: UserDefaults = .standard, version: Int = version) -> Bool {
        defaults.object(forKey: key) != nil && defaults.integer(forKey: key) < version
    }

    public static func markSeen(in defaults: UserDefaults = .standard, version: Int = version) {
        defaults.set(version, forKey: key)
    }
}
