import SwiftUI
import SwiftData

/// Subject page with Notes / Documents / Tasks / Schedule tabs, each backed by a real query.
struct SubjectDetailView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case notes
        case documents
        case tasks
        case schedule

        var id: String { rawValue }

        var title: LocalizedStringKey {
            switch self {
            case .notes: return "Ghi chú"
            case .documents: return "Tài liệu"
            case .tasks: return "Công việc"
            case .schedule: return "Lịch"
            }
        }
    }

    let subject: Subject

    @Environment(\.theme) private var theme
    @State private var tab: Tab = .notes
    @State private var isEditing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.spacingL) {
                header
                Picker("Mục", selection: $tab) {
                    ForEach(Tab.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 520)

                switch tab {
                case .notes: SubjectNotebooksTab(subjectID: subject.id)
                case .documents: SubjectDocumentsTab(subjectID: subject.id)
                case .tasks: SubjectTasksTab(subjectID: subject.id)
                case .schedule: SubjectScheduleTab(subjectID: subject.id)
                }
            }
            .padding(Metrics.spacingL)
            .frame(maxWidth: 1000, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background)
        .navigationTitle(Text(verbatim: subject.name))
        .toolbarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { isEditing = true } label: { Label("Sửa", systemImage: "pencil") }
            }
        }
        .sheet(isPresented: $isEditing) {
            SubjectEditorView(mode: .edit(subject))
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: Metrics.spacingM) {
            SubjectIconView(iconName: subject.iconName, colorHex: subject.colorHex, size: 72)
            VStack(alignment: .leading, spacing: Metrics.spacingXS) {
                Text(subject.name)
                    .font(SBFont.pageTitle)
                    .foregroundStyle(theme.foreground)
                    .accessibilityAddTraits(.isHeader)
                if !subject.summary.isEmpty {
                    Text(subject.summary).font(SBFont.body).foregroundStyle(theme.secondary)
                }
                if subject.archivedAt != nil {
                    Label("Đã lưu trữ", systemImage: "archivebox").font(SBFont.metadata).foregroundStyle(theme.secondary)
                }
            }
        }
    }
}

private struct SubjectNotebooksTab: View {
    @Environment(\.theme) private var theme
    @Query private var notebooks: [Notebook]

    init(subjectID: UUID) {
        let target: UUID? = subjectID
        _notebooks = Query(filter: #Predicate<Notebook> { $0.subjectId == target && $0.archivedAt == nil }, sort: \Notebook.updatedAt, order: .reverse)
    }

    var body: some View {
        SBCard {
            if notebooks.isEmpty {
                VStack(spacing: Metrics.spacingS) {
                    PhaseBadge(phase: 2)
                    EmptyStateView(systemImage: "book.closed", title: "Chưa có sổ ghi chú", message: "Trình viết tay với Apple Pencil sẽ có ở giai đoạn 2.")
                }
            } else {
                RecordList(items: notebooks.map { RecordList.Row(id: $0.id, title: $0.title, systemImage: "book.closed") })
            }
        }
    }
}

private struct SubjectDocumentsTab: View {
    @Query private var documents: [LibraryDocument]

    init(subjectID: UUID) {
        let target: UUID? = subjectID
        _documents = Query(filter: #Predicate<LibraryDocument> { $0.subjectId == target }, sort: \LibraryDocument.updatedAt, order: .reverse)
    }

    var body: some View {
        SBCard {
            if documents.isEmpty {
                VStack(spacing: Metrics.spacingS) {
                    PhaseBadge(phase: 3)
                    EmptyStateView(systemImage: "doc", title: "Chưa có tài liệu", message: "Nhập PDF/ảnh và chú thích sẽ có ở giai đoạn 3.")
                }
            } else {
                RecordList(items: documents.map { RecordList.Row(id: $0.id, title: $0.displayName, systemImage: "doc") })
            }
        }
    }
}

private struct SubjectTasksTab: View {
    @Query private var tasks: [StudyTask]

    init(subjectID: UUID) {
        let target: UUID? = subjectID
        _tasks = Query(filter: #Predicate<StudyTask> { $0.subjectId == target && $0.archivedAt == nil }, sort: \StudyTask.sortPosition)
    }

    var body: some View {
        SBCard {
            if tasks.isEmpty {
                VStack(spacing: Metrics.spacingS) {
                    PhaseBadge(phase: 4)
                    EmptyStateView(systemImage: "checklist", title: "Chưa có công việc", message: "Kanban và danh sách công việc sẽ có ở giai đoạn 4.")
                }
            } else {
                RecordList(items: tasks.map { RecordList.Row(id: $0.id, title: $0.title, systemImage: $0.status == .done ? "checkmark.circle.fill" : "circle") })
            }
        }
    }
}

private struct SubjectScheduleTab: View {
    @Query private var events: [LocalEvent]

    init(subjectID: UUID) {
        let target: UUID? = subjectID
        _events = Query(filter: #Predicate<LocalEvent> { $0.subjectId == target }, sort: \LocalEvent.startAt)
    }

    var body: some View {
        SBCard {
            if events.isEmpty {
                VStack(spacing: Metrics.spacingS) {
                    PhaseBadge(phase: 5)
                    EmptyStateView(systemImage: "calendar", title: "Chưa có lịch", message: "Sự kiện và lịch họp sẽ có ở giai đoạn 5.")
                }
            } else {
                RecordList(items: events.map { RecordList.Row(id: $0.id, title: $0.title, systemImage: "calendar") })
            }
        }
    }
}

/// Simple read-only list used until each feature's dedicated UI arrives.
private struct RecordList: View {
    @Environment(\.theme) private var theme
    struct Row: Identifiable {
        let id: UUID
        let title: String
        let systemImage: String
    }

    let items: [Row]

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingS) {
            ForEach(items) { item in
                Label(item.title, systemImage: item.systemImage)
                    .foregroundStyle(theme.foreground)
                    .frame(minHeight: Metrics.minTouchTarget, alignment: .leading)
            }
        }
    }
}
