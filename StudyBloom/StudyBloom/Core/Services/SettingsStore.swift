import Foundation
import Observation

enum Handedness: String, CaseIterable, Codable, Sendable, Identifiable {
    case right
    case left

    var id: String { rawValue }
}

/// Small user preferences persisted in UserDefaults.
///
/// Large or relational data lives in SwiftData; these are per-device UI preferences that the
/// Phase 6 backup archive will include as a settings JSON section.
@Observable
@MainActor
final class SettingsStore {
    enum Key {
        static let theme = "settings.theme"
        static let timeZoneID = "settings.timeZoneID"
        static let handedness = "settings.handedness"
    }

    @ObservationIgnored private let defaults: UserDefaults

    var themeID: ThemeID {
        didSet { defaults.set(themeID.rawValue, forKey: Key.theme) }
    }

    /// IANA identifier; defaults to Asia/Ho_Chi_Minh. Change it through `setTimeZone(id:)`.
    private(set) var timeZoneID: String {
        didSet { defaults.set(timeZoneID, forKey: Key.timeZoneID) }
    }

    /// Ignores unknown identifiers so a bad value can never be persisted.
    func setTimeZone(id: String) {
        guard AppCalendar.isValidTimeZoneID(id) else { return }
        timeZoneID = id
    }

    var handedness: Handedness {
        didSet { defaults.set(handedness.rawValue, forKey: Key.handedness) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.themeID = defaults.string(forKey: Key.theme).flatMap(ThemeID.init(rawValue:)) ?? .strawberryMilk
        let storedZone = defaults.string(forKey: Key.timeZoneID) ?? AppCalendar.defaultTimeZoneID
        self.timeZoneID = AppCalendar.isValidTimeZoneID(storedZone) ? storedZone : AppCalendar.defaultTimeZoneID
        self.handedness = defaults.string(forKey: Key.handedness).flatMap(Handedness.init(rawValue:)) ?? .right
    }

    var timeZone: TimeZone { AppCalendar.resolvedTimeZone(id: timeZoneID) }

    /// Gregorian, Monday-first, in the user's chosen time zone.
    var calendar: Calendar { AppCalendar.make(timeZoneID: timeZoneID) }
}
