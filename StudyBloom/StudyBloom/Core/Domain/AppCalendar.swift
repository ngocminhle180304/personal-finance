import Foundation

/// Builds the calendar the whole app uses for "today", week ranges and display.
///
/// Rules from the spec: Gregorian, week starts Monday, default time zone Asia/Ho_Chi_Minh,
/// the user may override the time zone in Settings.
enum AppCalendar {
    static let defaultTimeZoneID = "Asia/Ho_Chi_Minh"

    static func make(timeZoneID: String, locale: Locale = .autoupdatingCurrent) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = resolvedTimeZone(id: timeZoneID)
        calendar.locale = locale
        calendar.firstWeekday = 2 // Monday
        calendar.minimumDaysInFirstWeek = 4 // ISO 8601
        return calendar
    }

    /// Falls back to the default zone for unknown identifiers instead of crashing.
    static func resolvedTimeZone(id: String) -> TimeZone {
        if let zone = TimeZone(identifier: id) { return zone }
        if let zone = TimeZone(identifier: defaultTimeZoneID) { return zone }
        return TimeZone(secondsFromGMT: 7 * 3600) ?? .current
    }

    static func isValidTimeZoneID(_ id: String) -> Bool {
        TimeZone(identifier: id) != nil
    }

    /// [start of local day, start of next local day)
    static func dayInterval(containing date: Date, calendar: Calendar) -> DateInterval {
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        return DateInterval(start: start, end: end)
    }

    /// Monday-based week containing `date`.
    static func weekInterval(containing date: Date, calendar: Calendar) -> DateInterval {
        if let interval = calendar.dateInterval(of: .weekOfYear, for: date) { return interval }
        let day = dayInterval(containing: date, calendar: calendar)
        return DateInterval(start: day.start, duration: 7 * 86_400)
    }
}

/// Part of the day used for the Home greeting.
enum DayPart: Equatable {
    case morning
    case afternoon
    case evening

    /// 04:00–10:59 morning, 11:00–17:59 afternoon, otherwise evening.
    static func of(_ date: Date, calendar: Calendar) -> DayPart {
        let hour = calendar.component(.hour, from: date)
        switch hour {
        case 4..<11: return .morning
        case 11..<18: return .afternoon
        default: return .evening
        }
    }
}
