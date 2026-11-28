import Foundation

/// A calendar day with no time and no time zone ("2026-11-28").
///
/// Used for date-only task due dates and all-day events so that the stored day never
/// drifts when the device or app time zone changes. Converting to an instant always
/// requires an explicit `Calendar` (which carries the time zone).
struct LocalDate: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    let year: Int
    let month: Int
    let day: Int

    /// Returns nil for impossible dates such as 2026-02-30.
    init?(year: Int, month: Int, day: Int) {
        guard (1...9999).contains(year), (1...12).contains(month), (1...31).contains(day) else { return nil }
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        let calendar = LocalDate.referenceCalendar
        guard let date = calendar.date(from: components) else { return nil }
        let roundTrip = calendar.dateComponents([.year, .month, .day], from: date)
        guard roundTrip.year == year, roundTrip.month == month, roundTrip.day == day else { return nil }
        self.year = year
        self.month = month
        self.day = day
    }

    /// Parses strict ISO "yyyy-MM-dd".
    init?(isoString: String) {
        let parts = isoString.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3,
              parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              parts.allSatisfy({ $0.allSatisfy(\.isASCII) && $0.allSatisfy(\.isNumber) }),
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2])
        else { return nil }
        self.init(year: y, month: m, day: d)
    }

    /// The local day that contains `date` in `calendar.timeZone`.
    init(date: Date, calendar: Calendar) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        // Components from a valid Date in the Gregorian calendar are always valid.
        self.year = c.year ?? 1970
        self.month = c.month ?? 1
        self.day = c.day ?? 1
    }

    var isoString: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    var description: String { isoString }

    /// The first instant of this day in `calendar.timeZone`.
    func startOfDay(in calendar: Calendar) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = 0
        guard let date = calendar.date(from: components) else {
            preconditionFailure("LocalDate \(isoString) is validated at construction")
        }
        // In zones where midnight does not exist on DST days, `date(from:)` already moves forward.
        return calendar.startOfDay(for: date)
    }

    func adding(days: Int) -> LocalDate {
        let calendar = LocalDate.referenceCalendar
        let base = startOfDay(in: calendar)
        guard let moved = calendar.date(byAdding: .day, value: days, to: base) else { return self }
        return LocalDate(date: moved, calendar: calendar)
    }

    static func < (lhs: LocalDate, rhs: LocalDate) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    // Codable as the ISO string so archives stay human readable.
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let value = LocalDate(isoString: raw) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid local date \(raw)")
        }
        self = value
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(isoString)
    }

    /// Gregorian + UTC: only used for pure day arithmetic, never for display.
    private static let referenceCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? TimeZone(secondsFromGMT: 0)!
        return calendar
    }()
}
