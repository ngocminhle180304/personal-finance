import SwiftUI
import UIKit

extension Color {
    /// Builds a color from a hex token. Invalid tokens render magenta in debug so they are noticed.
    init(hex: String) {
        if let rgb = RGBColor(hex: hex) {
            self.init(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: 1)
        } else {
            assertionFailure("Invalid color token \(hex)")
            self.init(.sRGB, red: 1, green: 0, blue: 1, opacity: 1)
        }
    }

    /// Light/dark adaptive color from two hex tokens.
    init(light: String, dark: String) {
        let lightColor = UIColor(Color(hex: light))
        let darkColor = UIColor(Color(hex: dark))
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? darkColor : lightColor
        })
    }

    /// Best-effort sRGB hex for colors picked with ColorPicker.
    func hexString() -> String? {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a) else { return nil }
        return RGBColor(red: Double(r), green: Double(g), blue: Double(b)).hexString
    }
}

/// Semantic SwiftUI colors for the active theme. Views must use these, not raw hex.
struct Theme: Equatable {
    let id: ThemeID
    let background: Color
    let surface: Color
    let accent: Color
    let accentStrong: Color
    let onAccent: Color
    let lavender: Color
    let mint: Color
    let butter: Color
    let sky: Color
    let foreground: Color
    let secondary: Color
    let destructive: Color
    let focus: Color
    let separator: Color

    init(palette: ThemePalette) {
        let l = palette.light
        let d = palette.dark
        id = palette.id
        background = Color(light: l.background, dark: d.background)
        surface = Color(light: l.surface, dark: d.surface)
        accent = Color(light: l.accent, dark: d.accent)
        accentStrong = Color(light: l.accentStrong, dark: d.accentStrong)
        onAccent = Color(light: l.onAccent, dark: d.onAccent)
        lavender = Color(light: l.lavender, dark: d.lavender)
        mint = Color(light: l.mint, dark: d.mint)
        butter = Color(light: l.butter, dark: d.butter)
        sky = Color(light: l.sky, dark: d.sky)
        foreground = Color(light: l.foreground, dark: d.foreground)
        secondary = Color(light: l.secondary, dark: d.secondary)
        destructive = Color(light: l.destructive, dark: d.destructive)
        focus = Color(light: l.focus, dark: d.focus)
        separator = Color(light: l.separator, dark: d.separator)
    }

    static func == (lhs: Theme, rhs: Theme) -> Bool { lhs.id == rhs.id }

    static func of(_ id: ThemeID) -> Theme { Theme(palette: .palette(for: id)) }

    static let strawberryMilk = Theme.of(.strawberryMilk)
}

extension EnvironmentValues {
    @Entry var theme: Theme = .strawberryMilk
}

/// Spacing (8pt grid), radii and type scale from the spec.
enum Metrics {
    static let grid: CGFloat = 8
    static let spacingXS: CGFloat = 4
    static let spacingS: CGFloat = 8
    static let spacingM: CGFloat = 16
    static let spacingL: CGFloat = 24
    static let spacingXL: CGFloat = 32

    static let cardRadius: CGFloat = 20
    static let controlRadius: CGFloat = 14
    static let minTouchTarget: CGFloat = 44
}

/// Type scale that scales with Dynamic Type (base sizes 32/22/17/14 pt).
enum SBFont {
    static var pageTitle: Font { .system(.largeTitle, design: .rounded).weight(.bold) }
    static var sectionTitle: Font { .system(.title2, design: .rounded).weight(.semibold) }
    static var body: Font { .body }
    static var metadata: Font { .subheadline }
    static var caption: Font { .footnote }
}

extension ThemeID {
    var displayName: LocalizedStringResource {
        switch self {
        case .strawberryMilk: return "Sữa dâu"
        case .matcha: return "Matcha"
        case .lavender: return "Oải hương"
        case .blueberry: return "Việt quất"
        case .peach: return "Đào"
        }
    }
}
