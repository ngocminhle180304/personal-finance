#if DEBUG
import SwiftUI
import SwiftData

/// Sample records for SwiftUI previews ONLY. Never referenced by production code paths:
/// the app starts with an empty store and shows real empty states.
@MainActor
enum PreviewSeed {
    static func container(seeded: Bool = true) -> ModelContainer {
        do {
            let container = try PersistenceController.makeInMemoryContainer()
            if seeded { try seed(container.mainContext) }
            return container
        } catch {
            fatalError("Preview container failed: \(error)")
        }
    }

    static func settings() -> SettingsStore {
        SettingsStore(defaults: UserDefaults(suiteName: "StudyBloom.previews") ?? .standard)
    }

    private static func seed(_ context: ModelContext) throws {
        let repository = SwiftDataSubjectRepository(context: context)
        let calculus = try repository.create(SubjectDraft(name: "Giải tích", iconName: "function", colorHex: "#DCD6F7", summary: "Sáng thứ Hai, thứ Tư"))
        _ = try repository.create(SubjectDraft(name: "Vật lý", iconName: "atom", colorHex: "#D5EBDC"))
        _ = try repository.create(SubjectDraft(name: "Tiếng Anh", iconName: "character.book.closed", colorHex: "#F8E9B4"))
        let now = Date()
        let calendar = AppCalendar.make(timeZoneID: AppCalendar.defaultTimeZoneID)
        let today = LocalDate(date: now, calendar: calendar)
        context.insert(StudyTask(subjectId: calculus.id, title: "Bài tập chương 3", priority: .high, dueLocalDate: today.adding(days: 1), sortPosition: 1, createdAt: now, updatedAt: now))
        context.insert(StudyTask(subjectId: nil, title: "Đăng ký học phần", dueLocalDate: today.adding(days: -1), sortPosition: 2, createdAt: now, updatedAt: now))
        let start = calendar.date(byAdding: .hour, value: 2, to: now) ?? now
        context.insert(LocalEvent(subjectId: calculus.id, title: "Lớp Giải tích", startAt: start, endAt: start.addingTimeInterval(5400), isAllDay: false, timezoneId: AppCalendar.defaultTimeZoneID, createdAt: now, updatedAt: now))
        try context.save()
    }
}

#Preview("Home – seeded") {
    NavigationStack { HomeView(navigate: { _ in }) }
        .modelContainer(PreviewSeed.container())
        .environment(PreviewSeed.settings())
}

#Preview("Home – empty") {
    NavigationStack { HomeView(navigate: { _ in }) }
        .modelContainer(PreviewSeed.container(seeded: false))
        .environment(PreviewSeed.settings())
}

#Preview("Subjects") {
    NavigationStack { SubjectsView() }
        .modelContainer(PreviewSeed.container())
        .environment(PreviewSeed.settings())
}

#Preview("Settings – Matcha") {
    NavigationStack { SettingsView() }
        .environment(\.theme, .of(.matcha))
        .environment(PreviewSeed.settings())
}
#endif
