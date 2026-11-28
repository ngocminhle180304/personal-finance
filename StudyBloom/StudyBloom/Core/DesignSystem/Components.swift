import SwiftUI

/// Rounded surface card used across the app.
struct SBCard<Content: View>: View {
    @Environment(\.theme) private var theme
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(Metrics.spacingM)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous)
                    .strokeBorder(theme.separator, lineWidth: 1)
            )
    }
}

/// Card with a section title and optional trailing accessory.
struct SBSection<Content: View, Accessory: View>: View {
    @Environment(\.theme) private var theme
    private let title: LocalizedStringKey
    private let systemImage: String
    private let content: Content
    private let accessory: Accessory

    init(_ title: LocalizedStringKey, systemImage: String, @ViewBuilder accessory: () -> Accessory, @ViewBuilder content: () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.accessory = accessory()
        self.content = content()
    }

    var body: some View {
        SBCard {
            VStack(alignment: .leading, spacing: Metrics.spacingM) {
                HStack(alignment: .firstTextBaseline) {
                    Label(title, systemImage: systemImage)
                        .font(SBFont.sectionTitle)
                        .foregroundStyle(theme.foreground)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Metrics.spacingS)
                    accessory
                }
                content
            }
        }
    }
}

extension SBSection where Accessory == EmptyView {
    init(_ title: LocalizedStringKey, systemImage: String, @ViewBuilder content: () -> Content) {
        self.init(title, systemImage: systemImage, accessory: { EmptyView() }, content: content)
    }
}

/// Meaningful empty state: icon, title, explanation and an optional action.
struct EmptyStateView: View {
    @Environment(\.theme) private var theme
    let systemImage: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var actionTitle: LocalizedStringKey?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: Metrics.spacingS) {
            Image(systemName: systemImage)
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(theme.accentStrong)
                .frame(width: 56, height: 56)
                .background(theme.lavender.opacity(0.6), in: Circle())
                .accessibilityHidden(true)
            Text(title)
                .font(.headline)
                .foregroundStyle(theme.foreground)
                .multilineTextAlignment(.center)
            Text(message)
                .font(SBFont.metadata)
                .foregroundStyle(theme.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(SBPrimaryButtonStyle())
                    .padding(.top, Metrics.spacingXS)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Metrics.spacingM)
        .accessibilityElement(children: .contain)
    }
}

/// Filled accent button. Text uses the dark `onAccent` ink so it stays readable on pastel.
struct SBPrimaryButtonStyle: ButtonStyle {
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(theme.onAccent)
            .padding(.horizontal, Metrics.spacingM)
            .frame(minHeight: Metrics.minTouchTarget)
            .background(theme.accent, in: RoundedRectangle(cornerRadius: Metrics.controlRadius, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
            .contentShape(RoundedRectangle(cornerRadius: Metrics.controlRadius, style: .continuous))
    }
}

/// Neutral surface button with a border.
struct SBSecondaryButtonStyle: ButtonStyle {
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(theme.foreground)
            .padding(.horizontal, Metrics.spacingM)
            .frame(minHeight: Metrics.minTouchTarget)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: Metrics.controlRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Metrics.controlRadius, style: .continuous)
                    .strokeBorder(theme.separator, lineWidth: 1)
            )
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
            .contentShape(RoundedRectangle(cornerRadius: Metrics.controlRadius, style: .continuous))
    }
}

/// Small pill telling the user which roadmap phase delivers a feature. Used instead of fake UI.
struct PhaseBadge: View {
    @Environment(\.theme) private var theme
    let phase: Int

    var body: some View {
        Text("Giai đoạn \(phase)")
            .font(.caption.weight(.semibold))
            .foregroundStyle(theme.onAccent)
            .padding(.horizontal, Metrics.spacingS)
            .padding(.vertical, 2)
            .background(theme.butter, in: Capsule())
            .accessibilityLabel(Text("Sẽ có ở giai đoạn \(phase)"))
    }
}

/// Circular subject icon on its pastel fill.
struct SubjectIconView: View {
    @Environment(\.theme) private var theme
    let iconName: String
    let colorHex: String
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: iconName)
            .font(.system(size: size * 0.45, weight: .medium))
            .foregroundStyle(theme.onAccent)
            .frame(width: size, height: size)
            .background(Color(hex: RGBColor(hex: colorHex)?.hexString ?? SubjectColorPalette.defaultHex), in: Circle())
            .accessibilityHidden(true)
    }
}
