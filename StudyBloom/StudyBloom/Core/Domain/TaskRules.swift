import Foundation

enum TaskStatus: String, CaseIterable, Codable, Sendable, Identifiable {
    case backlog
    case todo
    case inProgress
    case done

    var id: String { rawValue }
}

enum TaskPriority: String, CaseIterable, Codable, Sendable, Identifiable {
    case low
    case normal
    case high

    var id: String { rawValue }

    var rank: Int {
        switch self {
        case .high: return 0
        case .normal: return 1
        case .low: return 2
        }
    }
}

/// How a task is due. Date-only and timed due dates follow different overdue rules.
enum TaskDue: Equatable, Sendable {
    case none
    /// Due some time on this local day; overdue only after the local day ends.
    case dateOnly(LocalDate)
    /// Due at an exact instant.
    case timed(Date)

    /// Builds the due value from the stored task fields. A timed instant wins if both exist.
    init(dueAt: Date?, dueLocalDateISO: String?) {
        if let dueAt {
            self = .timed(dueAt)
        } else if let iso = dueLocalDateISO, let date = LocalDate(isoString: iso) {
            self = .dateOnly(date)
        } else {
            self = .none
        }
    }
}

enum DueDateRules {
    /// Overdue when the due date/time has passed and the task is not Done.
    /// A date-only task becomes overdue once its local day has ended.
    static func isOverdue(_ due: TaskDue, status: TaskStatus, now: Date, calendar: Calendar) -> Bool {
        guard status != .done else { return false }
        switch due {
        case .none:
            return false
        case .timed(let instant):
            return now > instant
        case .dateOnly(let day):
            return now >= day.adding(days: 1).startOfDay(in: calendar)
        }
    }

    /// The instant used to order tasks by due date. Date-only tasks sort at the end of their day,
    /// after timed tasks on the same day.
    static func sortInstant(_ due: TaskDue, calendar: Calendar) -> Date? {
        switch due {
        case .none: return nil
        case .timed(let instant): return instant
        case .dateOnly(let day): return day.adding(days: 1).startOfDay(in: calendar).addingTimeInterval(-1)
        }
    }

    /// Not done, has a due date, and is overdue or due before the end of `today + withinDays`.
    static func isDueSoon(_ due: TaskDue, status: TaskStatus, now: Date, calendar: Calendar, withinDays: Int) -> Bool {
        guard status != .done, let instant = sortInstant(due, calendar: calendar) else { return false }
        let today = LocalDate(date: now, calendar: calendar)
        let horizon = today.adding(days: withinDays + 1).startOfDay(in: calendar)
        return instant < horizon
    }
}

enum TaskStatusRules {
    /// completedAt is stamped when a task enters Done and cleared when it leaves Done.
    static func completedAt(from old: TaskStatus, to new: TaskStatus, previous: Date?, now: Date) -> Date? {
        switch (old == .done, new == .done) {
        case (false, true): return now
        case (true, false): return nil
        case (true, true): return previous ?? now
        case (false, false): return nil
        }
    }
}
