import SwiftUI
import SwiftData

/// Dashboard built only from real local records. Every widget has a meaningful empty state.
struct HomeView: View {
    let navigate: (AppSection) -> Void

    @Environment(\.theme) private var theme
    @Environment(SettingsStore.self) private var settings
    @Environment(\.scenePhase) private var scenePhase

    @Query(filter: #Predicate<Subject> { $0.archivedAt == nil }, sort: [SortDescriptor(\Subject.sortPosition), SortDescriptor(\Subject.name)])
    private var subjects: [Subject]
    @Query(filter: #Predicate<StudyTask> { $0.archivedAt == nil })
    private var tasks: [StudyTask]
    @Query(sort: \LocalEvent.startAt)
    private var events: [LocalEvent]
    @Query(filter: #Predicate<Notebook> { $0.archivedAt == nil }, sort: \Notebook.updatedAt, order: .reverse)
    private var notebooks: [Notebook]
    @Query(sort: \LibraryDocument.updatedAt, order: .reverse)
    private var documents: [LibraryDocument]

    @State private var now = Date()
    @State private var isCreatingSubject = false

    var body: some View {
        let calendar = settings.calendar
        let subjectsByID = Dictionary(subjects.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.spacingL) {
                header(calendar: calendar)
                QuickActionsRow(onNewSubject: { isCreatingSubject = true })

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 340), spacing: Metrics.spacingM, alignment: .top)], alignment: .leading, spacing: Metrics.spacingM) {
                    TodayScheduleCard(
                        events: DashboardLogic.todaysEvents(events.map(\.snapshot), now: now, calendar: calendar),
                        calendar: calendar,
                        subjectsByID: subjectsByID
                    )
                    DueSoonCard(
                        tasks: DashboardLogic.dueSoon(tasks.map(\.snapshot), now: now, calendar: calendar),
                        now: now,
                        calendar: calendar,
                        subjectsByID: subjectsByID
                    )
                    RecentItemsCard(notebooks: Array(notebooks.prefix(5)), documents: Array(documents.prefix(5)), calendar: calendar)
                }

                SubjectsOverviewCard(
                    subjects: subjects,
                    onCreate: { isCreatingSubject = true },
                    onShowAll: { navigate(.subjects) }
                )
            }
            .padding(Metrics.spacingL)
            .frame(maxWidth: 1200, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background)
        .navigationTitle(Text("Trang chủ"))
        .toolbarTitleDisplayMode(.inline)
        .sheet(isPresented: $isCreatingSubject) {
            SubjectEditorView(mode: .create)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { now = Date() }
        }
        .task {
            // Keep "today" and overdue labels current while the dashboard is visible.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                now = Date()
            }
        }
    }

    private func header(calendar: Calendar) -> some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXS) {
            Text(greeting(for: DayPart.of(now, calendar: calendar)))
                .font(SBFont.pageTitle)
                .foregroundStyle(theme.foreground)
                .accessibilityAddTraits(.isHeader)
            Text(now.formatted(Date.FormatStyle(date: .complete, time: .omitted, calendar: calendar, timeZone: calendar.timeZone)))
                .font(SBFont.metadata)
                .foregroundStyle(theme.secondary)
        }
    }

    private func greeting(for part: DayPart) -> LocalizedStringKey {
        switch part {
        case .morning: return "Chào buổi sáng"
        case .afternoon: return "Chào buổi chiều"
        case .evening: return "Chào buổi tối"
        }
    }
}

// MARK: - Quick actions

private struct QuickActionsRow: View {
    let onNewSubject: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Metrics.spacingS) { buttons }
            VStack(alignment: .leading, spacing: Metrics.spacingS) { buttons }
        }
    }

    @ViewBuilder
    private var buttons: some View {
        Button(action: onNewSubject) {
            Label("Môn học mới", systemImage: "plus")
        }
        .buttonStyle(SBPrimaryButtonStyle())
        .accessibilityIdentifier("home.newSubject")

        // Not implemented yet: shown disabled with the phase that delivers them, never as fake actions.
        UnavailableQuickAction(title: "Ghi chú mới", systemImage: "square.and.pencil", phase: 2)
        UnavailableQuickAction(title: "Nhập PDF", systemImage: "square.and.arrow.down", phase: 3)
        UnavailableQuickAction(title: "Công việc mới", systemImage: "checklist", phase: 4)
    }
}

private struct UnavailableQuickAction: View {
    let title: LocalizedStringKey
    let systemImage: String
    let phase: Int

    var body: some View {
        Button {} label: {
            HStack(spacing: Metrics.spacingS) {
                Label(title, systemImage: systemImage)
                PhaseBadge(phase: phase)
            }
        }
        .buttonStyle(SBSecondaryButtonStyle())
        .disabled(true)
        .accessibilityHint(Text("Sẽ có ở giai đoạn \(phase)"))
    }
}

// MARK: - Cards

private struct TodayScheduleCard: View {
    @Environment(\.theme) private var theme
    let events: [EventSnapshot]
    let calendar: Calendar
    let subjectsByID: [UUID: Subject]

    var body: some View {
        SBSection("Lịch hôm nay", systemImage: "calendar") {
            if events.isEmpty {
                EmptyStateView(
                    systemImage: "sun.max",
                    title: "Hôm nay chưa có lịch",
                    message: "Sự kiện cá nhân và lịch họp từ Outlook/Google sẽ hiện ở đây (giai đoạn 5)."
                )
            } else {
                VStack(alignment: .leading, spacing: Metrics.spacingS) {
                    ForEach(events) { event in
                        HStack(alignment: .top, spacing: Metrics.spacingS) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(color(for: event.subjectID))
                                .frame(width: 4)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(event.title).font(.body.weight(.medium)).foregroundStyle(theme.foreground)
                                Text(timeLabel(event)).font(SBFont.metadata).foregroundStyle(theme.secondary)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    private func color(for subjectID: UUID?) -> Color {
        guard let subjectID, let subject = subjectsByID[subjectID] else { return theme.sky }
        return Color(hex: subject.colorHex)
    }

    private func timeLabel(_ event: EventSnapshot) -> String {
        switch event.timing {
        case .allDay:
            return String(localized: "Cả ngày")
        case .timed(let start, let end):
            let style = Date.FormatStyle(date: .omitted, time: .shortened, calendar: calendar, timeZone: calendar.timeZone)
            return "\(start.formatted(style)) – \(end.formatted(style))"
        }
    }
}

private struct DueSoonCard: View {
    @Environment(\.theme) private var theme
    let tasks: [TaskSnapshot]
    let now: Date
    let calendar: Calendar
    let subjectsByID: [UUID: Subject]

    var body: some View {
        SBSection("Sắp đến hạn", systemImage: "clock") {
            if tasks.isEmpty {
                EmptyStateView(
                    systemImage: "checkmark.circle",
                    title: "Không có việc sắp đến hạn",
                    message: "Công việc có hạn trong 7 ngày tới hoặc đã quá hạn sẽ hiện ở đây."
                )
            } else {
                VStack(alignment: .leading, spacing: Metrics.spacingS) {
                    ForEach(tasks) { task in
                        let overdue = DueDateRules.isOverdue(task.due, status: task.status, now: now, calendar: calendar)
                        HStack(spacing: Metrics.spacingS) {
                            Circle()
                                .fill(task.subjectID.flatMap { subjectsByID[$0] }.map { Color(hex: $0.colorHex) } ?? theme.lavender)
                                .frame(width: 10, height: 10)
                                .accessibilityHidden(true)
                            Text(task.title).foregroundStyle(theme.foreground)
                            Spacer(minLength: Metrics.spacingS)
                            if overdue {
                                Label("Quá hạn", systemImage: "exclamationmark.circle")
                                    .labelStyle(.titleAndIcon)
                                    .font(SBFont.metadata.weight(.semibold))
                                    .foregroundStyle(theme.destructive)
                            }
                            Text(dueLabel(task.due)).font(SBFont.metadata).foregroundStyle(theme.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    private func dueLabel(_ due: TaskDue) -> String {
        switch due {
        case .none:
            return ""
        case .dateOnly(let day):
            return day.startOfDay(in: calendar).formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, calendar: calendar, timeZone: calendar.timeZone))
        case .timed(let instant):
            return instant.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened, calendar: calendar, timeZone: calendar.timeZone))
        }
    }
}

private struct RecentItemsCard: View {
    @Environment(\.theme) private var theme
    let notebooks: [Notebook]
    let documents: [LibraryDocument]
    let calendar: Calendar

    private struct Item: Identifiable {
        let id: UUID
        let title: String
        let systemImage: String
        let updatedAt: Date
    }

    var body: some View {
        let items = (notebooks.map { Item(id: $0.id, title: $0.title, systemImage: "book.closed", updatedAt: $0.updatedAt) }
            + documents.map { Item(id: $0.id, title: $0.displayName, systemImage: "doc", updatedAt: $0.updatedAt) })
            .sorted { $0.updatedAt > $1.updatedAt }
            .prefix(6)

        SBSection("Gần đây", systemImage: "clock.arrow.circlepath") {
            if items.isEmpty {
                EmptyStateView(
                    systemImage: "tray",
                    title: "Chưa có ghi chú hay tài liệu",
                    message: "Sổ ghi chú (giai đoạn 2) và tài liệu nhập vào (giai đoạn 3) bạn mở gần đây sẽ hiện ở đây."
                )
            } else {
                VStack(alignment: .leading, spacing: Metrics.spacingS) {
                    ForEach(Array(items)) { item in
                        HStack {
                            Label(item.title, systemImage: item.systemImage).foregroundStyle(theme.foreground)
                            Spacer()
                            Text(item.updatedAt.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, calendar: calendar, timeZone: calendar.timeZone)))
                                .font(SBFont.metadata)
                                .foregroundStyle(theme.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }
}

private struct SubjectsOverviewCard: View {
    @Environment(\.theme) private var theme
    let subjects: [Subject]
    let onCreate: () -> Void
    let onShowAll: () -> Void

    var body: some View {
        SBSection("Môn học", systemImage: "books.vertical", accessory: {
            if !subjects.isEmpty {
                Button("Xem tất cả", action: onShowAll)
                    .font(SBFont.metadata.weight(.semibold))
                    .frame(minHeight: Metrics.minTouchTarget)
            }
        }) {
            if subjects.isEmpty {
                EmptyStateView(
                    systemImage: "books.vertical",
                    title: "Chưa có môn học",
                    message: "Tạo môn học đầu tiên để sắp xếp ghi chú, tài liệu, công việc và lịch.",
                    actionTitle: "Tạo môn học",
                    action: onCreate
                )
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: Metrics.spacingS)], spacing: Metrics.spacingS) {
                    ForEach(subjects) { subject in
                        Button(action: onShowAll) {
                            HStack(spacing: Metrics.spacingS) {
                                SubjectIconView(iconName: subject.iconName, colorHex: subject.colorHex, size: 36)
                                Text(subject.name)
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(theme.foreground)
                                    .lineLimit(2)
                                Spacer(minLength: 0)
                            }
                            .padding(Metrics.spacingS)
                            .frame(minHeight: Metrics.minTouchTarget)
                            .background(theme.background, in: RoundedRectangle(cornerRadius: Metrics.controlRadius, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
