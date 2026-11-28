import Foundation
import SwiftData

/// What would be affected if a subject were permanently deleted.
struct SubjectDeletionImpact: Equatable {
    var notebooks: Int = 0
    var documents: Int = 0
    var tasks: Int = 0
    var events: Int = 0

    var isEmpty: Bool { notebooks + documents + tasks + events == 0 }
}

@MainActor
protocol SubjectRepository {
    func subjects(includeArchived: Bool) throws -> [Subject]
    func subject(id: UUID) throws -> Subject?
    @discardableResult func create(_ draft: SubjectDraft) throws -> Subject
    func update(_ subject: Subject, with draft: SubjectDraft) throws
    func archive(_ subject: Subject) throws
    func restore(_ subject: Subject) throws
    func deletionImpact(of subject: Subject) throws -> SubjectDeletionImpact
    /// Reassigns everything that references the subject (to `target`, or to "no subject" when nil),
    /// then deletes only the subject record. Never cascades to notes, files, tasks or events.
    func delete(_ subject: Subject, reassigningTo target: UUID?) throws
}

@MainActor
final class SwiftDataSubjectRepository: SubjectRepository {
    private let context: ModelContext
    private let now: () -> Date

    init(context: ModelContext, now: @escaping () -> Date = Date.init) {
        self.context = context
        self.now = now
    }

    func subjects(includeArchived: Bool) throws -> [Subject] {
        var descriptor = FetchDescriptor<Subject>(sortBy: [SortDescriptor(\.sortPosition), SortDescriptor(\.name)])
        if !includeArchived {
            descriptor.predicate = #Predicate<Subject> { $0.archivedAt == nil }
        }
        return try context.fetch(descriptor)
    }

    func subject(id: UUID) throws -> Subject? {
        var descriptor = FetchDescriptor<Subject>(predicate: #Predicate<Subject> { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    @discardableResult
    func create(_ draft: SubjectDraft) throws -> Subject {
        let valid = try draft.validated()
        let existing = try subjects(includeArchived: true)
        try ensureUniqueName(valid.name, among: existing, excluding: nil)
        let timestamp = now()
        let subject = Subject(
            name: valid.name,
            iconName: valid.iconName,
            colorHex: valid.colorHex,
            summary: valid.summary,
            sortPosition: SortPosition.appended(after: existing.map(\.sortPosition).max()),
            createdAt: timestamp,
            updatedAt: timestamp
        )
        context.insert(subject)
        try saveOrRollback()
        return subject
    }

    func update(_ subject: Subject, with draft: SubjectDraft) throws {
        let valid = try draft.validated()
        try ensureUniqueName(valid.name, among: try subjects(includeArchived: true), excluding: subject.id)
        subject.name = valid.name
        subject.iconName = valid.iconName
        subject.colorHex = valid.colorHex
        subject.summary = valid.summary
        subject.updatedAt = now()
        try saveOrRollback()
    }

    func archive(_ subject: Subject) throws {
        guard subject.archivedAt == nil else { return }
        let timestamp = now()
        subject.archivedAt = timestamp
        subject.updatedAt = timestamp
        try saveOrRollback()
    }

    func restore(_ subject: Subject) throws {
        guard subject.archivedAt != nil else { return }
        try ensureUniqueName(subject.name, among: try subjects(includeArchived: false), excluding: subject.id)
        subject.archivedAt = nil
        subject.updatedAt = now()
        try saveOrRollback()
    }

    func deletionImpact(of subject: Subject) throws -> SubjectDeletionImpact {
        let target: UUID? = subject.id
        return SubjectDeletionImpact(
            notebooks: try context.fetchCount(FetchDescriptor<Notebook>(predicate: #Predicate<Notebook> { $0.subjectId == target })),
            documents: try context.fetchCount(FetchDescriptor<LibraryDocument>(predicate: #Predicate<LibraryDocument> { $0.subjectId == target })),
            tasks: try context.fetchCount(FetchDescriptor<StudyTask>(predicate: #Predicate<StudyTask> { $0.subjectId == target })),
            events: try context.fetchCount(FetchDescriptor<LocalEvent>(predicate: #Predicate<LocalEvent> { $0.subjectId == target }))
        )
    }

    func delete(_ subject: Subject, reassigningTo target: UUID?) throws {
        if let target {
            guard target != subject.id, try self.subject(id: target) != nil else {
                throw SubjectRepositoryError.invalidReassignmentTarget
            }
        }
        let source: UUID? = subject.id
        let timestamp = now()
        for notebook in try context.fetch(FetchDescriptor<Notebook>(predicate: #Predicate<Notebook> { $0.subjectId == source })) {
            notebook.subjectId = target
            notebook.updatedAt = timestamp
        }
        for document in try context.fetch(FetchDescriptor<LibraryDocument>(predicate: #Predicate<LibraryDocument> { $0.subjectId == source })) {
            document.subjectId = target
            document.updatedAt = timestamp
        }
        for task in try context.fetch(FetchDescriptor<StudyTask>(predicate: #Predicate<StudyTask> { $0.subjectId == source })) {
            task.subjectId = target
            task.updatedAt = timestamp
        }
        for event in try context.fetch(FetchDescriptor<LocalEvent>(predicate: #Predicate<LocalEvent> { $0.subjectId == source })) {
            event.subjectId = target
            event.updatedAt = timestamp
        }
        context.delete(subject)
        // One save = one transaction: either everything is reassigned and the subject is gone, or nothing changed.
        try saveOrRollback()
    }

    // MARK: - Helpers

    private func ensureUniqueName(_ name: String, among subjects: [Subject], excluding id: UUID?) throws {
        let clash = subjects.contains { other in
            other.id != id && other.archivedAt == nil && SubjectDraft.namesConflict(other.name, name)
        }
        if clash { throw SubjectValidationError.duplicateName }
    }

    private func saveOrRollback() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}

enum SubjectRepositoryError: Error, Equatable {
    case invalidReassignmentTarget
}

extension SubjectRepositoryError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .invalidReassignmentTarget:
            return String(localized: "Môn học được chọn để chuyển dữ liệu không tồn tại.")
        }
    }
}
