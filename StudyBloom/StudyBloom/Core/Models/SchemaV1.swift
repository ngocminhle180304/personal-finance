import Foundation
import SwiftData

/// Version 1 of the on-disk schema.
///
/// Rules:
/// - Never edit a shipped version in place. Add `SchemaV2` and a `MigrationStage` instead.
/// - Cross-entity references are UUIDs (`subjectId`, `notebookId`, `taskId`), not SwiftData
///   relationships, so archiving/deleting a subject can never cascade by accident and backup
///   archives map 1:1 to the logical model in the spec. The repository layer enforces integrity.
/// - Enums are stored as raw strings (`statusRaw`) so predicates and future migrations stay simple.
/// - Binary data (drawings, PDFs) lives in files referenced by relative paths, never in records.
enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            Subject.self,
            Notebook.self,
            NotePage.self,
            LibraryDocument.self,
            StudyTask.self,
            ChecklistItem.self,
            LocalEvent.self,
        ]
    }

    @Model
    final class Subject {
        @Attribute(.unique) var id: UUID
        var name: String
        var iconName: String
        var colorHex: String
        var summary: String
        var sortPosition: Double
        var archivedAt: Date?
        var createdAt: Date
        var updatedAt: Date

        init(id: UUID = UUID(), name: String, iconName: String, colorHex: String, summary: String, sortPosition: Double, archivedAt: Date? = nil, createdAt: Date, updatedAt: Date) {
            self.id = id
            self.name = name
            self.iconName = iconName
            self.colorHex = colorHex
            self.summary = summary
            self.sortPosition = sortPosition
            self.archivedAt = archivedAt
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }

        var isArchived: Bool { archivedAt != nil }
    }

    /// Editor arrives in Phase 2; the record exists now so Home/Subjects can show real data.
    @Model
    final class Notebook {
        @Attribute(.unique) var id: UUID
        var subjectId: UUID?
        var title: String
        var coverHex: String
        var defaultTemplateId: String
        var archivedAt: Date?
        var createdAt: Date
        var updatedAt: Date

        init(id: UUID = UUID(), subjectId: UUID?, title: String, coverHex: String, defaultTemplateId: String, archivedAt: Date? = nil, createdAt: Date, updatedAt: Date) {
            self.id = id
            self.subjectId = subjectId
            self.title = title
            self.coverHex = coverHex
            self.defaultTemplateId = defaultTemplateId
            self.archivedAt = archivedAt
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    final class NotePage {
        @Attribute(.unique) var id: UUID
        var notebookId: UUID
        var position: Double
        /// Canonical page size in points; ink coordinates are relative to this.
        var widthPt: Double
        var heightPt: Double
        var templateId: String
        var paperColorHex: String
        /// Relative path under the storage root (see `StorageLayout`).
        var drawingPath: String
        var thumbnailPath: String?
        var createdAt: Date
        var updatedAt: Date

        init(id: UUID = UUID(), notebookId: UUID, position: Double, widthPt: Double, heightPt: Double, templateId: String, paperColorHex: String, drawingPath: String, thumbnailPath: String? = nil, createdAt: Date, updatedAt: Date) {
            self.id = id
            self.notebookId = notebookId
            self.position = position
            self.widthPt = widthPt
            self.heightPt = heightPt
            self.templateId = templateId
            self.paperColorHex = paperColorHex
            self.drawingPath = drawingPath
            self.thumbnailPath = thumbnailPath
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    /// Imported file metadata (Phase 3 import). Named to avoid clashing with SwiftUI/UIKit "Document".
    @Model
    final class LibraryDocument {
        @Attribute(.unique) var id: UUID
        var subjectId: UUID?
        var displayName: String
        /// Uniform Type Identifier, e.g. "com.adobe.pdf".
        var contentType: String
        var relativePath: String
        /// SHA-256 hex of the original bytes; the original is never modified.
        var originalHash: String
        var byteSize: Int64
        var pageCount: Int?
        var sourceProvider: String?
        var externalFileId: String?
        var tags: [String]
        var createdAt: Date
        var updatedAt: Date

        init(id: UUID = UUID(), subjectId: UUID?, displayName: String, contentType: String, relativePath: String, originalHash: String, byteSize: Int64, pageCount: Int?, sourceProvider: String? = nil, externalFileId: String? = nil, tags: [String] = [], createdAt: Date, updatedAt: Date) {
            self.id = id
            self.subjectId = subjectId
            self.displayName = displayName
            self.contentType = contentType
            self.relativePath = relativePath
            self.originalHash = originalHash
            self.byteSize = byteSize
            self.pageCount = pageCount
            self.sourceProvider = sourceProvider
            self.externalFileId = externalFileId
            self.tags = tags
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    /// Named `StudyTask` to avoid shadowing Swift Concurrency's `Task`.
    @Model
    final class StudyTask {
        @Attribute(.unique) var id: UUID
        var subjectId: UUID?
        var title: String
        var body: String
        var statusRaw: String
        var priorityRaw: String
        var startAt: Date?
        /// Exact due instant for timed tasks.
        var dueAt: Date?
        /// "yyyy-MM-dd" for date-only tasks (no time zone drift).
        var dueLocalDate: String?
        var tags: [String]
        var reminderAt: Date?
        var sortPosition: Double
        var completedAt: Date?
        var archivedAt: Date?
        var createdAt: Date
        var updatedAt: Date

        init(id: UUID = UUID(), subjectId: UUID?, title: String, body: String = "", status: TaskStatus = .todo, priority: TaskPriority = .normal, startAt: Date? = nil, dueAt: Date? = nil, dueLocalDate: LocalDate? = nil, tags: [String] = [], reminderAt: Date? = nil, sortPosition: Double, completedAt: Date? = nil, archivedAt: Date? = nil, createdAt: Date, updatedAt: Date) {
            self.id = id
            self.subjectId = subjectId
            self.title = title
            self.body = body
            self.statusRaw = status.rawValue
            self.priorityRaw = priority.rawValue
            self.startAt = startAt
            self.dueAt = dueAt
            self.dueLocalDate = dueLocalDate?.isoString
            self.tags = tags
            self.reminderAt = reminderAt
            self.sortPosition = sortPosition
            self.completedAt = completedAt
            self.archivedAt = archivedAt
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }

        var status: TaskStatus { TaskStatus(rawValue: statusRaw) ?? .todo }
        var priority: TaskPriority { TaskPriority(rawValue: priorityRaw) ?? .normal }
        var due: TaskDue { TaskDue(dueAt: dueAt, dueLocalDateISO: dueLocalDate) }

        var snapshot: TaskSnapshot {
            TaskSnapshot(id: id, title: title, subjectID: subjectId, status: status, priority: priority, due: due, sortPosition: sortPosition)
        }
    }

    @Model
    final class ChecklistItem {
        @Attribute(.unique) var id: UUID
        var taskId: UUID
        var title: String
        var isDone: Bool
        var sortPosition: Double

        init(id: UUID = UUID(), taskId: UUID, title: String, isDone: Bool = false, sortPosition: Double) {
            self.id = id
            self.taskId = taskId
            self.title = title
            self.isDone = isDone
            self.sortPosition = sortPosition
        }
    }

    /// A personal event created in the app (external calendars are read via EventKit in Phase 5
    /// and are never stored here).
    @Model
    final class LocalEvent {
        @Attribute(.unique) var id: UUID
        var subjectId: UUID?
        var title: String
        /// Instants for timed events. For all-day events these mirror the local dates in `timezoneId`.
        var startAt: Date
        var endAt: Date
        var isAllDay: Bool
        /// "yyyy-MM-dd" start and exclusive end for all-day events.
        var allDayStart: String?
        var allDayEndExclusive: String?
        var timezoneId: String
        var location: String?
        var notes: String?
        var reminderOffsetMinutes: Int?
        var createdAt: Date
        var updatedAt: Date

        init(id: UUID = UUID(), subjectId: UUID?, title: String, startAt: Date, endAt: Date, isAllDay: Bool, allDayStart: LocalDate? = nil, allDayEndExclusive: LocalDate? = nil, timezoneId: String, location: String? = nil, notes: String? = nil, reminderOffsetMinutes: Int? = nil, createdAt: Date, updatedAt: Date) {
            self.id = id
            self.subjectId = subjectId
            self.title = title
            self.startAt = startAt
            self.endAt = endAt
            self.isAllDay = isAllDay
            self.allDayStart = allDayStart?.isoString
            self.allDayEndExclusive = allDayEndExclusive?.isoString
            self.timezoneId = timezoneId
            self.location = location
            self.notes = notes
            self.reminderOffsetMinutes = reminderOffsetMinutes
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }

        var snapshot: EventSnapshot {
            if isAllDay,
               let start = allDayStart.flatMap(LocalDate.init(isoString:)),
               let end = allDayEndExclusive.flatMap(LocalDate.init(isoString:)) {
                return EventSnapshot(id: id, title: title, subjectID: subjectId, timing: .allDay(start: start, endExclusive: end))
            }
            return EventSnapshot(id: id, title: title, subjectID: subjectId, timing: .timed(start: startAt, end: endAt))
        }
    }
}

// The app always refers to the current schema version through these aliases.
typealias Subject = SchemaV1.Subject
typealias Notebook = SchemaV1.Notebook
typealias NotePage = SchemaV1.NotePage
typealias LibraryDocument = SchemaV1.LibraryDocument
typealias StudyTask = SchemaV1.StudyTask
typealias ChecklistItem = SchemaV1.ChecklistItem
typealias LocalEvent = SchemaV1.LocalEvent

enum StudyBloomMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}
