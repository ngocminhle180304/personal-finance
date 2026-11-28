import SwiftUI
import SwiftData

@main
struct StudyBloomApp: App {
    @State private var bootstrap = AppBootstrap.start()

    var body: some Scene {
        WindowGroup {
            switch bootstrap {
            case .ready(let environment):
                ThemedRoot(settings: environment.settings) {
                    RootView()
                }
                .environment(environment.settings)
                .environment(\.appDirectories, environment.directories)
                .modelContainer(environment.container)
            case .failed(let message):
                StartupErrorView(message: message)
            }
        }
    }
}

/// Applies the active theme to the environment and the window tint.
private struct ThemedRoot<Content: View>: View {
    let settings: SettingsStore
    @ViewBuilder let content: () -> Content

    var body: some View {
        let theme = Theme.of(settings.themeID)
        content()
            .environment(\.theme, theme)
            .tint(theme.accentStrong)
    }
}

/// Shown when the store cannot be opened. It never deletes or resets data.
struct StartupErrorView: View {
    let message: String

    var body: some View {
        let theme = Theme.strawberryMilk
        VStack(spacing: Metrics.spacingM) {
            Image(systemName: "externaldrive.badge.exclamationmark")
                .font(.system(size: 44))
                .foregroundStyle(theme.destructive)
                .accessibilityHidden(true)
            Text("Không mở được dữ liệu")
                .font(SBFont.pageTitle)
                .foregroundStyle(theme.foreground)
            Text("StudyBloom không xoá hay ghi đè dữ liệu của bạn. Hãy thử mở lại ứng dụng. Nếu lỗi vẫn còn, đừng gỡ cài đặt ứng dụng (gỡ sẽ xoá dữ liệu); hãy ghi lại thông báo dưới đây.")
                .font(SBFont.body)
                .foregroundStyle(theme.secondary)
                .multilineTextAlignment(.center)
            Text(verbatim: message)
                .font(.footnote.monospaced())
                .foregroundStyle(theme.foreground)
                .textSelection(.enabled)
                .padding()
                .background(theme.surface, in: RoundedRectangle(cornerRadius: Metrics.controlRadius))
        }
        .padding(Metrics.spacingXL)
        .frame(maxWidth: 640)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
    }
}
