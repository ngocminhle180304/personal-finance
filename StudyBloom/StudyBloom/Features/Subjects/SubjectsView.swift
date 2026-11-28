import SwiftUI
import SwiftData

struct SubjectsView: View {
    private enum Filter: String, CaseIterable, Identifiable {
        case active
        case archived
        var id: String { rawValue }
        var title: LocalizedStringKey { self == .active ? "Đang học" : "Đã lưu trữ" }
    }

    @Environment(\.theme) private var theme
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor(\Subject.sortPosition), SortDescriptor(\Subject.name)])
    private var allSubjects: [Subject]

    @State private var scope: Filter = .active
    @State private var searchText = ""
    @State private var editorMode: SubjectEditorView.Mode?
    @State private var pendingDeletion: PendingDeletion?
    @State private var errorMessage: String?

    private var visibleSubjects: [Subject] {
        let byState = allSubjects.filter { scope == .active ? $0.archivedAt == nil : $0.archivedAt != nil }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return byState }
        return byState.filter { $0.name.localizedStandardContains(query) || $0.summary.localizedStandardContains(query) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.spacingM) {
                Picker("Bộ lọc", selection: $scope) {
                    ForEach(Filter.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 360)
                .accessibilityIdentifier("subjects.filter")

                content
            }
            .padding(Metrics.spacingL)
            .frame(maxWidth: 1200, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background)
        .navigationTitle(Text("Môn học"))
        .searchable(text: $searchText, prompt: Text("Tìm môn học"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editorMode = .create
                } label: {
                    Label("Môn học mới", systemImage: "plus")
                }
                .keyboardShortcut("n", modifiers: [.command, .shift])
                .accessibilityIdentifier("subjects.add")
            }
        }
        .navigationDestination(for: Subject.self) { subject in
            SubjectDetailView(subject: subject)
        }
        .sheet(item: $editorMode) { mode in
            SubjectEditorView(mode: mode)
        }
        .sheet(item: $pendingDeletion) { pending in
            SubjectDeletionSheet(pending: pending, otherSubjects: allSubjects.filter { $0.id != pending.subject.id && $0.archivedAt == nil }) { target in
                perform { try repository.delete(pending.subject, reassigningTo: target) }
            }
        }
        .alert(
            Text("Không thực hiện được"),
            isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } }),
            actions: { Button("OK", role: .cancel) {} },
            message: { Text(verbatim: errorMessage ?? "") }
        )
    }

    @ViewBuilder
    private var content: some View {
        let subjects = visibleSubjects
        if subjects.isEmpty {
            SBCard {
                if !searchText.isEmpty {
                    EmptyStateView(systemImage: "magnifyingglass", title: "Không tìm thấy môn học", message: "Thử từ khoá khác.")
                } else if scope == .archived {
                    EmptyStateView(systemImage: "archivebox", title: "Chưa có môn học lưu trữ", message: "Môn học đã lưu trữ vẫn giữ nguyên ghi chú, tài liệu và công việc.")
                } else {
                    EmptyStateView(
                        systemImage: "books.vertical",
                        title: "Chưa có môn học",
                        message: "Môn học giúp gom ghi chú, tài liệu, công việc và lịch theo từng chủ đề.",
                        actionTitle: "Tạo môn học",
                        action: { editorMode = .create }
                    )
                }
            }
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: Metrics.spacingM)], spacing: Metrics.spacingM) {
                ForEach(subjects) { subject in
                    NavigationLink(value: subject) {
                        SubjectTile(subject: subject)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("subject.tile.\(subject.name)")
                    .contextMenu { menu(for: subject) }
                    .accessibilityActions { accessibilityActions(for: subject) }
                }
            }
        }
    }

    @ViewBuilder
    private func menu(for subject: Subject) -> some View {
        Button { editorMode = .edit(subject) } label: { Label("Sửa", systemImage: "pencil") }
        if subject.archivedAt == nil {
            Button { perform { try repository.archive(subject) } } label: { Label("Lưu trữ", systemImage: "archivebox") }
        } else {
            Button { perform { try repository.restore(subject) } } label: { Label("Khôi phục", systemImage: "arrow.uturn.backward") }
        }
        Divider()
        Button(role: .destructive) { requestDeletion(of: subject) } label: { Label("Xoá vĩnh viễn…", systemImage: "trash") }
    }

    @ViewBuilder
    private func accessibilityActions(for subject: Subject) -> some View {
        Button("Sửa") { editorMode = .edit(subject) }
        if subject.archivedAt == nil {
            Button("Lưu trữ") { perform { try repository.archive(subject) } }
        } else {
            Button("Khôi phục") { perform { try repository.restore(subject) } }
        }
        Button("Xoá vĩnh viễn…") { requestDeletion(of: subject) }
    }

    private var repository: SwiftDataSubjectRepository {
        SwiftDataSubjectRepository(context: modelContext)
    }

    private func requestDeletion(of subject: Subject) {
        perform {
            let impact = try repository.deletionImpact(of: subject)
            pendingDeletion = PendingDeletion(subject: subject, impact: impact)
        }
    }

    private func perform(_ work: () throws -> Void) {
        do {
            try work()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct PendingDeletion: Identifiable {
    let subject: Subject
    let impact: SubjectDeletionImpact
    var id: UUID { subject.id }
}

/// Grid tile for one subject.
struct SubjectTile: View {
    @Environment(\.theme) private var theme
    let subject: Subject

    var body: some View {
        SBCard {
            HStack(alignment: .top, spacing: Metrics.spacingM) {
                SubjectIconView(iconName: subject.iconName, colorHex: subject.colorHex, size: 52)
                VStack(alignment: .leading, spacing: Metrics.spacingXS) {
                    Text(subject.name)
                        .font(.headline)
                        .foregroundStyle(theme.foreground)
                        .lineLimit(2)
                    if !subject.summary.isEmpty {
                        Text(subject.summary)
                            .font(SBFont.metadata)
                            .foregroundStyle(theme.secondary)
                            .lineLimit(2)
                    }
                    if subject.archivedAt != nil {
                        Label("Đã lưu trữ", systemImage: "archivebox")
                            .font(SBFont.caption)
                            .foregroundStyle(theme.secondary)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(theme.secondary)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: Metrics.cardRadius))
        .accessibilityElement(children: .combine)
    }
}

/// Permanent deletion with an impact summary and reassignment. Nothing linked is deleted.
struct SubjectDeletionSheet: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    let pending: PendingDeletion
    let otherSubjects: [Subject]
    let onConfirm: (UUID?) -> Void

    @State private var target: UUID?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Môn học “\(pending.subject.name)” sẽ bị xoá vĩnh viễn. Ghi chú, tài liệu, công việc và sự kiện sẽ KHÔNG bị xoá.")
                        .foregroundStyle(theme.foreground)
                    if !pending.impact.isEmpty {
                        LabeledContent("Sổ ghi chú", value: pending.impact.notebooks, format: .number)
                        LabeledContent("Tài liệu", value: pending.impact.documents, format: .number)
                        LabeledContent("Công việc", value: pending.impact.tasks, format: .number)
                        LabeledContent("Sự kiện", value: pending.impact.events, format: .number)
                    }
                } footer: {
                    Text("Gợi ý: nếu chỉ muốn ẩn môn học, hãy dùng Lưu trữ.")
                }
                if !pending.impact.isEmpty {
                    Section("Chuyển dữ liệu liên quan sang") {
                        Picker("Môn học", selection: $target) {
                            Text("Không thuộc môn nào").tag(UUID?.none)
                            ForEach(otherSubjects) { subject in
                                Text(subject.name).tag(UUID?.some(subject.id))
                            }
                        }
                    }
                }
            }
            .navigationTitle(Text("Xoá môn học"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Huỷ") { dismiss() }
                }
                ToolbarItem(placement: .destructiveAction) {
                    Button("Xoá", role: .destructive) {
                        onConfirm(target)
                        dismiss()
                    }
                    .accessibilityIdentifier("subjects.confirmDelete")
                }
            }
        }
    }
}
