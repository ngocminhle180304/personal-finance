import Foundation

enum EventTimeError: Error, Equatable {
    case endBeforeStart
    case allDayEndNotAfterStart
}

enum EventTimeRules {
    /// Timed events: end >= start.
    static func validateTimed(start: Date, end: Date) throws {
        if end < start { throw EventTimeError.endBeforeStart }
    }

    /// All-day events use an exclusive end date, so a one-day event is [d, d+1).
    static func validateAllDay(start: LocalDate, endExclusive: LocalDate) throws {
        if endExclusive <= start { throw EventTimeError.allDayEndNotAfterStart }
    }

    /// Whether a timed event overlaps a [start, end) interval. Zero-length events count
    /// when their instant falls inside the interval.
    static func timedEvent(start: Date, end: Date, overlaps interval: DateInterval) -> Bool {
        if start == end { return start >= interval.start && start < interval.end }
        return start < interval.end && end > interval.start
    }

    static func allDayEvent(start: LocalDate, endExclusive: LocalDate, covers day: LocalDate) -> Bool {
        start <= day && day < endExclusive
    }
}
