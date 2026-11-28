import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(\.theme) private var theme
    @Environment(SettingsStore.self) private var settings
    @Environment(\.appDirectories) private var directories
    @Environment(\.openURL) private var openURL

    @State private var storageBytes: Int64?

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                ThemePickerGrid(selection: $settings.themeID)
            } header: {
                Text("Giao diện")
            } footer: {
                Text("Chủ đề áp dụng ngay cho toàn bộ ứng dụng. Chế độ tối dùng nền trung tính và giữ màu nhấn.")
            }

            Section {
                LabeledContent("Ngôn ngữ hiện tại") {
                    Text(currentLanguageName).foregroundStyle(theme.secondary)
                }
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                } label: {
                    Label("Đổi ngôn ngữ trong Cài đặt iPad", systemImage: "globe")
                }
            } header: {
                Text("Ngôn ngữ")
            } footer: {
                Text("Mặc định tiếng Việt; có tiếng Anh. iPadOS cho phép chọn ngôn ngữ riêng cho từng ứng dụng.")
            }

            Section {
                NavigationLink {
                    TimeZonePickerView(selectedID: settings.timeZoneID) { settings.setTimeZone(id: $0) }
                } label: {
                    LabeledContent("Múi giờ") {
                        Text(verbatim: settings.timeZoneID).foregroundStyle(theme.secondary)
                    }
                }
                .accessibilityIdentifier("settings.timeZone")
                LabeledContent("Tuần bắt đầu") {
                    Text("Thứ Hai").foregroundStyle(theme.secondary)
                }
            } header: {
                Text("Thời gian")
            } footer: {
                Text("Dùng để xác định “hôm nay”, hạn chót theo ngày và lịch tuần.")
            }

            Section {
                Picker("Tay thuận", selection: $settings.handedness) {
                    Text("Tay phải").tag(Handedness.right)
                    Text("Tay trái").tag(Handedness.left)
                }
                LaterPhaseRow(title: "Bút và giấy mặc định", phase: 2)
            } header: {
                Text("Viết tay")
            } footer: {
                Text("Vị trí thanh công cụ nổi trong trình viết tay sẽ theo tay thuận (giai đoạn 2).")
            }

            Section {
                LaterPhaseRow(title: "Chọn lịch Outlook/Google", phase: 5)
            } header: {
                Text("Nguồn lịch")
            }

            Section {
                LaterPhaseRow(title: "Mục tiêu JLPT và mục tiêu hằng ngày", phase: 7)
                LaterPhaseRow(title: "Nhắc ôn tập hằng ngày", phase: 7)
            } header: {
                Text("Học tiếng Nhật")
            }

            Section {
                LaterPhaseRow(title: "Kết nối Google Classroom (chỉ đọc)", phase: 9)
            } header: {
                Text("Tài khoản bên ngoài")
            } footer: {
                Text("Đăng nhập Google chỉ dùng để đọc lớp học của bạn; StudyBloom không có tài khoản riêng và không bao giờ nộp bài hay sửa dữ liệu trên Classroom.")
            }

            Section {
                LabeledContent("Dung lượng đang dùng") {
                    if let storageBytes {
                        Text(storageBytes.formatted(.byteCount(style: .file))).foregroundStyle(theme.secondary)
                    } else {
                        ProgressView()
                    }
                }
                LaterPhaseRow(title: "Sao lưu và khôi phục", phase: 6)
            } header: {
                Text("Lưu trữ")
            } footer: {
                Text("Mọi dữ liệu nằm trên iPad này. Gỡ ứng dụng sẽ xoá dữ liệu; hãy sao lưu trước (giai đoạn 6).")
            }

            Section {
                Label("Không có tài khoản StudyBloom, máy chủ hay phân tích sử dụng.", systemImage: "lock.shield")
                Label("Ghi chú, tài liệu và công việc không bao giờ được tải lên tự động.", systemImage: "icloud.slash")
            } header: {
                Text("Quyền riêng tư")
            }

            Section {
                LabeledContent("Phiên bản", value: appVersion)
            } header: {
                Text("Giới thiệu")
            }
        }
        .scrollContentBackground(.hidden)
        .background(theme.background)
        .navigationTitle(Text("Cài đặt"))
        .task {
            guard let root = directories?.root else { storageBytes = 0; return }
            storageBytes = await StorageUsageCalculator.totalBytes(at: root)
        }
    }

    private var currentLanguageName: String {
        let code = Bundle.main.preferredLocalizations.first ?? "vi"
        return Locale.current.localizedString(forLanguageCode: code) ?? code
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }
}

private struct LaterPhaseRow: View {
    @Environment(\.theme) private var theme
    let title: LocalizedStringKey
    let phase: Int

    var body: some View {
        HStack {
            Text(title).foregroundStyle(theme.secondary)
            Spacer()
            PhaseBadge(phase: phase)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct ThemePickerGrid: View {
    @Environment(\.theme) private var theme
    @Binding var selection: ThemeID

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: Metrics.spacingS)], spacing: Metrics.spacingS) {
            ForEach(ThemePalette.all, id: \.id) { palette in
                let selected = palette.id == selection
                Button {
                    selection = palette.id
                } label: {
                    VStack(spacing: Metrics.spacingS) {
                        HStack(spacing: 4) {
                            swatch(palette.light.background)
                            swatch(palette.light.accent)
                            swatch(palette.light.accentStrong)
                        }
                        Text(palette.id.displayName)
                            .font(SBFont.metadata.weight(selected ? .semibold : .regular))
                            .foregroundStyle(theme.foreground)
                    }
                    .padding(Metrics.spacingS)
                    .frame(maxWidth: .infinity, minHeight: 72)
                    .background(theme.surface, in: RoundedRectangle(cornerRadius: Metrics.controlRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Metrics.controlRadius, style: .continuous)
                            .strokeBorder(selected ? theme.accentStrong : theme.separator, lineWidth: selected ? 2 : 1)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("settings.theme.\(palette.id.rawValue)")
            }
        }
        .padding(.vertical, Metrics.spacingXS)
    }

    private func swatch(_ hex: String) -> some View {
        Circle()
            .fill(Color(hex: hex))
            .frame(width: 22, height: 22)
            .overlay(Circle().strokeBorder(Color.black.opacity(0.08), lineWidth: 1))
            .accessibilityHidden(true)
    }
}

/// Searchable list of IANA time zones.
struct TimeZonePickerView: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    let selectedID: String
    let onSelect: (String) -> Void
    @State private var query = ""

    private var identifiers: [String] {
        let all = TimeZone.knownTimeZoneIdentifiers.sorted()
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return all }
        return all.filter { $0.localizedCaseInsensitiveContains(trimmed) }
    }

    var body: some View {
        List {
            Section {
                row(AppCalendar.defaultTimeZoneID, note: Text("Mặc định"))
            }
            Section {
                ForEach(identifiers, id: \.self) { id in
                    row(id, note: nil)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(theme.background)
        .searchable(text: $query, prompt: Text("Tìm múi giờ"))
        .navigationTitle(Text("Múi giờ"))
    }

    private func row(_ id: String, note: Text?) -> some View {
        Button {
            onSelect(id)
            dismiss()
        } label: {
            HStack {
                VStack(alignment: .leading) {
                    Text(verbatim: id).foregroundStyle(theme.foreground)
                    if let note { note.font(SBFont.caption).foregroundStyle(theme.secondary) }
                }
                Spacer()
                if id == selectedID {
                    Image(systemName: "checkmark").foregroundStyle(theme.accentStrong)
                        .accessibilityLabel(Text("Đang chọn"))
                }
            }
            .frame(minHeight: Metrics.minTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
