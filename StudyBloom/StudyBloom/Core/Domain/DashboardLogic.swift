import Foundation

/// Value snapshot of a task, so dashboard rules are testable without SwiftData.
struct TaskSnapshot: Equatable, Identifiable, Sendable {
    let id: UUID
    let title: String
    let subjectID: UUID?
    let status: TaskStatus
    let priority: TaskPriority
    let due: TaskDue
    let sortPosition: Double
}

/// Value snapshot of a local event for "Today" computations.
struct EventSnapshot: Equatable, Identifiable, Sendable {
    enum Timing: Equatable, Sendable {
        case timed(start: Date, end: Date)
        case allDay(start: LocalDate, endExclusive: LocalDate)
    }

    let id: UUID
    let title: String
    let subjectID: UUID?
    let timing: Timing
}

enum DashboardLogic {
    /// Open tasks that are overdue or due within `withinDays`, earliest first, then priority.
    static func dueSoon(_ tasks: [TaskSnapshot], now: Date, calendar: Calendar, withinDays: Int = 7, limit: Int = 8) -> [TaskSnapshot] {
        let filtered = tasks.filter {
            DueDateRules.isDueSoon($0.due, status: $0.status, now: now, calendar: calendar, withinDays: withinDays)
        }
        let sorted = filtered.sorted { a, b in
            let da = DueDateRules.sortInstant(a.due, calendar: calendar) ?? .distantFuture
            let db = DueDateRules.sortInstant(b.due, calendar: calendar) ?? .distantFuture
            if da != db { return da < db }
            if a.priority.rank != b.priority.rank { return a.priority.rank < b.priority.rank }
            return a.sortPosition < b.sortPosition
        }
        return Array(sorted.prefix(limit))
    }

    /// Events happening on the local day of `now`: all-day first, then by start time.
    static func todaysEvents(_ events: [EventSnapshot], now: Date, calendar: Calendar) -> [EventSnapshot] {
        let interval = AppCalendar.dayInterval(containing: now, calendar: calendar)
        let today = LocalDate(date: now, calendar: calendar)
        let matching = events.filter { event in
            switch event.timing {
            case .timed(let start, let end):
                return EventTimeRules.timedEvent(start: start, end: end, overlaps: interval)
            case .allDay(let start, let endExclusive):
                return EventTimeRules.allDayEvent(start: start, endExclusive: endExclusive, covers: today)
            }
        }
        return matching.sorted { a, b in
            switch (a.timing, b.timing) {
            case (.allDay, .timed): return true
            case (.timed, .allDay): return false
            case (.allDay, .allDay): return a.title.localizedStandardCompare(b.title) == .orderedAscending
            case (.timed(let sa, _), .timed(let sb, _)):
                if sa != sb { return sa < sb }
                return a.title.localizedStandardCompare(b.title) == .orderedAscending
            }
        }
    }
}
