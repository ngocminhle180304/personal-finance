import SwiftUI

/// Top-level sections. Navigation is independent from business logic: features only receive
/// a `navigate` closure, never the selection state itself.
enum AppSection: String, CaseIterable, Identifiable, Hashable {
    case home
    case subjects
    case library
    case calendar
    case tasks
    case japanese
    case courses
    case settings

    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .home: return "Trang chủ"
        case .subjects: return "Môn học"
        case .library: return "Thư viện"
        case .calendar: return "Lịch"
        case .tasks: return "Công việc"
        case .japanese: return "Tiếng Nhật"
        case .courses: return "Khoá học"
        case .settings: return "Cài đặt"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house"
        case .subjects: return "books.vertical"
        case .library: return "doc.on.doc"
        case .calendar: return "calendar"
        case .tasks: return "checklist"
        case .japanese: return "character.book.closed.ja"
        case .courses: return "graduationcap"
        case .settings: return "gearshape"
        }
    }

    /// ⌘1…⌘8 keyboard shortcuts (sidebar order).
    var shortcut: KeyEquivalent {
        KeyEquivalent(Character(String((AppSection.allCases.firstIndex(of: self) ?? 0) + 1)))
    }
}

struct RootView: View {
    @Environment(\.theme) private var theme
    @State private var selection: AppSection? = .home
    @State private var columnVisibility: NavigationSplitViewVisibility = .automatic

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            List(selection: $selection) {
                ForEach(AppSection.allCases) { section in
                    NavigationLink(value: section) {
                        Label(section.title, systemImage: section.systemImage)
                            .font(.body.weight(.medium))
                            .frame(minHeight: Metrics.minTouchTarget)
                    }
                    .accessibilityIdentifier("sidebar.\(section.rawValue)")
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
            .background(theme.background)
            .navigationTitle("StudyBloom")
            .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 320)
        } detail: {
            let current = selection ?? .home
            NavigationStack {
                detail(for: current)
            }
            .id(current) // fresh navigation stack per section
        }
        .navigationSplitViewStyle(.balanced)
        .background(keyboardShortcuts)
    }

    @ViewBuilder
    private func detail(for section: AppSection) -> some View {
        switch section {
        case .home:
            HomeView(navigate: { selection = $0 })
        case .subjects:
            SubjectsView()
        case .library:
            UpcomingFeatureView(
                section: .library, phase: 3,
                message: "Nhập PDF và ảnh từ Tệp (kể cả Google Drive), viết tay trên từng trang PDF và xuất bản sao có chú thích."
            )
        case .calendar:
            UpcomingFeatureView(
                section: .calendar, phase: 5,
                message: "Lịch cá nhân và lịch Outlook/Google đã thêm trong Cài đặt iPad, xem theo tháng, tuần, ngày."
            )
        case .tasks:
            UpcomingFeatureView(
                section: .tasks, phase: 4,
                message: "Bảng Kanban với kéo thả, danh sách kiểm tra, hạn chót và nhắc nhở."
            )
        case .japanese:
            UpcomingFeatureView(
                section: .japanese, phase: 7,
                message: "Sổ từ vựng cá nhân, tra từ qua Mazii, ôn tập ngắt quãng và mục tiêu JLPT. Luyện viết Kanji theo thứ tự nét ở giai đoạn 8."
            )
        case .courses:
            UpcomingFeatureView(
                section: .courses, phase: 9,
                message: "Khoá học tự quản lý và kết nối Google Classroom chỉ đọc: bài tập, hạn nộp, tài liệu và tiến độ."
            )
        case .settings:
            SettingsView()
        }
    }

    /// Hidden buttons that register ⌘1…⌘8 for hardware keyboards.
    private var keyboardShortcuts: some View {
        ZStack {
            ForEach(AppSection.allCases) { section in
                Button(section.title) { selection = section }
                    .keyboardShortcut(section.shortcut, modifiers: .command)
            }
        }
        .opacity(0)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// Honest screen for sections delivered in later phases. It does not pretend to work.
struct UpcomingFeatureView: View {
    @Environment(\.theme) private var theme
    let section: AppSection
    let phase: Int
    let message: LocalizedStringKey

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.spacingL) {
                SBCard {
                    VStack(spacing: Metrics.spacingM) {
                        PhaseBadge(phase: phase)
                        EmptyStateView(
                            systemImage: section.systemImage,
                            title: "Chưa có trong bản này",
                            message: message
                        )
                    }
                }
                .frame(maxWidth: 560)
            }
            .padding(Metrics.spacingL)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background)
        .navigationTitle(section.title)
    }
}
