import XCTest
import SwiftData
@testable import StudyBloom

@MainActor
final class SubjectRepositoryTests: XCTestCase {
    private var container: ModelContainer!
    private var repository: SwiftDataSubjectRepository!
    private var clock = Date(timeIntervalSince1970: 1_800_000_000)

    override func setUp() async throws {
        container = try PersistenceController.makeInMemoryContainer()
        repository = SwiftDataSubjectRepository(context: container.mainContext, now: { [unowned self] in self.clock })
    }

    override func tearDown() async throws {
        repository = nil
        container = nil
    }

    func testCreateAppendsAndValidates() throws {
        let a = try repository.create(SubjectDraft(name: "Giải tích"))
        let b = try repository.create(SubjectDraft(name: "Vật lý", iconName: "atom", colorHex: "#D5EBDC"))
        XCTAssertLessThan(a.sortPosition, b.sortPosition)
        XCTAssertEqual(try repository.subjects(includeArchived: false).map(\.name), ["Giải tích", "Vật lý"])
        XCTAssertEqual(a.createdAt, clock)
        XCTAssertThrowsError(try repository.create(SubjectDraft(name: "giải tích"))) {
            XCTAssertEqual($0 as? SubjectValidationError, .duplicateName)
        }
        XCTAssertThrowsError(try repository.create(SubjectDraft(name: "")))
    }

    func testUpdateChangesFieldsAndTimestamp() throws {
        let subject = try repository.create(SubjectDraft(name: "Hoá"))
        clock = clock.addingTimeInterval(60)
        try repository.update(subject, with: SubjectDraft(name: "Hoá học", iconName: "flask", colorHex: "#F8E9B4", summary: "Hữu cơ"))
        XCTAssertEqual(subject.name, "Hoá học")
        XCTAssertEqual(subject.iconName, "flask")
        XCTAssertEqual(subject.summary, "Hữu cơ")
        XCTAssertEqual(subject.updatedAt, clock)
        XCTAssertNotEqual(subject.createdAt, subject.updatedAt)
    }

    func testArchiveHidesWithoutDeletingLinkedRecords() throws {
        let subject = try repository.create(SubjectDraft(name: "Sinh"))
        let context = container.mainContext
        context.insert(StudyTask(subjectId: subject.id, title: "Đọc chương 1", sortPosition: 1, createdAt: clock, updatedAt: clock))
        try context.save()

        try repository.archive(subject)
        XCTAssertNotNil(subject.archivedAt)
        XCTAssertTrue(try repository.subjects(includeArchived: false).isEmpty)
        XCTAssertEqual(try repository.subjects(includeArchived: true).count, 1)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<StudyTask>()), 1)

        try repository.restore(subject)
        XCTAssertNil(subject.archivedAt)
    }

    func testArchivedNameCanBeReusedButRestoreDetectsClash() throws {
        let old = try repository.create(SubjectDraft(name: "Anh văn"))
        try repository.archive(old)
        _ = try repository.create(SubjectDraft(name: "Anh văn"))
        XCTAssertThrowsError(try repository.restore(old)) {
            XCTAssertEqual($0 as? SubjectValidationError, .duplicateName)
        }
    }

    func testDeleteReassignsInsteadOfCascading() throws {
        let source = try repository.create(SubjectDraft(name: "Nguồn"))
        let target = try repository.create(SubjectDraft(name: "Đích"))
        let context = container.mainContext
        let notebook = Notebook(subjectId: source.id, title: "Sổ", coverHex: "#E8A9B8", defaultTemplateId: "ruled", createdAt: clock, updatedAt: clock)
        let task = StudyTask(subjectId: source.id, title: "Bài tập", sortPosition: 1, createdAt: clock, updatedAt: clock)
        let event = LocalEvent(subjectId: source.id, title: "Lớp", startAt: clock, endAt: clock.addingTimeInterval(3600), isAllDay: false, timezoneId: "Asia/Ho_Chi_Minh", createdAt: clock, updatedAt: clock)
        context.insert(notebook)
        context.insert(task)
        context.insert(event)
        try context.save()

        let impact = try repository.deletionImpact(of: source)
        XCTAssertEqual(impact, SubjectDeletionImpact(notebooks: 1, documents: 0, tasks: 1, events: 1))

        try repository.delete(source, reassigningTo: target.id)
        XCTAssertNil(try repository.subject(id: source.id))
        XCTAssertEqual(notebook.subjectId, target.id)
        XCTAssertEqual(task.subjectId, target.id)
        XCTAssertEqual(event.subjectId, target.id)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Notebook>()), 1)
    }

    func testDeleteWithoutTargetUnassigns() throws {
        let source = try repository.create(SubjectDraft(name: "Tạm"))
        let task = StudyTask(subjectId: source.id, title: "Việc", sortPosition: 1, createdAt: clock, updatedAt: clock)
        container.mainContext.insert(task)
        try container.mainContext.save()
        try repository.delete(source, reassigningTo: nil)
        XCTAssertNil(task.subjectId)
        XCTAssertEqual(try container.mainContext.fetchCount(FetchDescriptor<StudyTask>()), 1)
    }

    func testDeleteRejectsInvalidTarget() throws {
        let source = try repository.create(SubjectDraft(name: "X"))
        XCTAssertThrowsError(try repository.delete(source, reassigningTo: UUID()))
        XCTAssertThrowsError(try repository.delete(source, reassigningTo: source.id))
        XCTAssertNotNil(try repository.subject(id: source.id))
    }
}

/// Persists to a real file, drops the container, reopens it: simulates an app relaunch.
@MainActor
final class PersistenceRelaunchTests: XCTestCase {
    private var directory: URL!

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("StudyBloom-relaunch-\(UUID().uuidString)", isDirectory: true)
        try AppDirectories(root: directory).prepare()
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
    }

    func testSubjectsSurviveRelaunch() throws {
        let directories = AppDirectories(root: directory)
        let createdID: UUID
        do {
            let container = try PersistenceController.makeContainer(storeURL: directories.storeURL)
            let repository = SwiftDataSubjectRepository(context: container.mainContext)
            let subject = try repository.create(SubjectDraft(name: "Kinh tế vi mô", iconName: "chart.bar", colorHex: "#D7E7FA", summary: "Thứ Ba"))
            try repository.archive(try repository.create(SubjectDraft(name: "Cũ")))
            createdID = subject.id
        }

        let reopened = try PersistenceController.makeContainer(storeURL: directories.storeURL)
        let repository = SwiftDataSubjectRepository(context: reopened.mainContext)
        let subject = try XCTUnwrap(try repository.subject(id: createdID))
        XCTAssertEqual(subject.name, "Kinh tế vi mô")
        XCTAssertEqual(subject.iconName, "chart.bar")
        XCTAssertEqual(subject.colorHex, "#D7E7FA")
        XCTAssertEqual(subject.summary, "Thứ Ba")
        XCTAssertEqual(try repository.subjects(includeArchived: false).count, 1)
        XCTAssertEqual(try repository.subjects(includeArchived: true).count, 2)
    }

    func testStorageFoldersCreated() {
        for folder in StorageLayout.allFolders {
            var isDirectory: ObjCBool = false
            XCTAssertTrue(FileManager.default.fileExists(atPath: directory.appendingPathComponent(folder).path, isDirectory: &isDirectory))
            XCTAssertTrue(isDirectory.boolValue)
        }
    }

    func testTaskDueFieldsRoundTrip() throws {
        let storeURL = AppDirectories(root: directory).storeURL
        let id = UUID()
        do {
            let container = try PersistenceController.makeContainer(storeURL: storeURL)
            let now = Date()
            container.mainContext.insert(StudyTask(id: id, subjectId: nil, title: "Nộp báo cáo", status: .inProgress, priority: .high, dueLocalDate: LocalDate(isoString: "2026-12-01"), tags: ["lab"], sortPosition: 1, createdAt: now, updatedAt: now))
            try container.mainContext.save()
        }
        let reopened = try PersistenceController.makeContainer(storeURL: storeURL)
        let task = try XCTUnwrap(try reopened.mainContext.fetch(FetchDescriptor<StudyTask>(predicate: #Predicate { $0.id == id })).first)
        XCTAssertEqual(task.status, .inProgress)
        XCTAssertEqual(task.priority, .high)
        XCTAssertEqual(task.due, .dateOnly(LocalDate(isoString: "2026-12-01")!))
        XCTAssertEqual(task.tags, ["lab"])
    }
}

@MainActor
final class SettingsStoreTests: XCTestCase {
    func testDefaultsAndPersistence() {
        let suite = "StudyBloom.settings-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = SettingsStore(defaults: defaults)
        XCTAssertEqual(store.themeID, .strawberryMilk)
        XCTAssertEqual(store.timeZoneID, "Asia/Ho_Chi_Minh")
        XCTAssertEqual(store.handedness, .right)

        store.themeID = .matcha
        store.handedness = .left
        store.setTimeZone(id: "Europe/Paris")
        store.setTimeZone(id: "Invalid/Zone")

        let reloaded = SettingsStore(defaults: defaults)
        XCTAssertEqual(reloaded.themeID, .matcha)
        XCTAssertEqual(reloaded.handedness, .left)
        XCTAssertEqual(reloaded.timeZoneID, "Europe/Paris")
        XCTAssertEqual(reloaded.calendar.firstWeekday, 2)
    }

    func testCorruptStoredValuesFallBack() {
        let suite = "StudyBloom.settings-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("neon", forKey: SettingsStore.Key.theme)
        defaults.set("Mars/Base", forKey: SettingsStore.Key.timeZoneID)
        let store = SettingsStore(defaults: defaults)
        XCTAssertEqual(store.themeID, .strawberryMilk)
        XCTAssertEqual(store.timeZoneID, "Asia/Ho_Chi_Minh")
    }
}
