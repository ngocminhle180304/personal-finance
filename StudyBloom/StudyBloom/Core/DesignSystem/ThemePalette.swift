import Foundation

enum ThemeID: String, CaseIterable, Codable, Sendable, Identifiable {
    case strawberryMilk
    case matcha
    case lavender
    case blueberry
    case peach

    var id: String { rawValue }
}

/// Hex design tokens for one theme in one appearance. Pure data: contrast is unit tested.
///
/// Usage rules (keep text readable, avoid pastel-on-pastel):
/// - `foreground` / `secondary` are the only text colors on `background` and `surface`.
/// - `accent` and the pastel colors are fills only. Text on them uses `onAccent`.
/// - `accentStrong` is for tinted text, icons and focus on `background`/`surface`.
struct ThemeTokens: Equatable, Sendable {
    let background: String
    let surface: String
    let accent: String
    let accentStrong: String
    let onAccent: String
    let lavender: String
    let mint: String
    let butter: String
    let sky: String
    let foreground: String
    let secondary: String
    let destructive: String
    let focus: String
    let separator: String
}

struct ThemePalette: Equatable, Sendable {
    let id: ThemeID
    let light: ThemeTokens
    let dark: ThemeTokens

    static func palette(for id: ThemeID) -> ThemePalette {
        switch id {
        case .strawberryMilk: return strawberryMilk
        case .matcha: return matcha
        case .lavender: return lavender
        case .blueberry: return blueberry
        case .peach: return peach
        }
    }

    static let all: [ThemePalette] = ThemeID.allCases.map(palette(for:))

    // Shared pastel fills and ink.
    private static let onAccentInk = "#332D3A"
    private static let darkBackground = "#1D1A21"
    private static let darkSurface = "#29252F"
    private static let darkForeground = "#F4EFF6"
    private static let darkSecondary = "#C4BBCA"

    private static func make(id: ThemeID, background: String, accent: String, accentStrong: String, foreground: String, secondary: String) -> ThemePalette {
        let light = ThemeTokens(
            background: background, surface: "#FFFFFF",
            accent: accent, accentStrong: accentStrong, onAccent: onAccentInk,
            lavender: "#DCD6F7", mint: "#D5EBDC", butter: "#F8E9B4", sky: "#D7E7FA",
            foreground: foreground, secondary: secondary,
            destructive: "#B3261E", focus: "#4B4BC8", separator: "#E7E0E3"
        )
        let dark = ThemeTokens(
            background: darkBackground, surface: darkSurface,
            accent: accent, accentStrong: accent, onAccent: onAccentInk,
            lavender: "#4A4463", mint: "#3C5346", butter: "#5A5236", sky: "#3B4B60",
            foreground: darkForeground, secondary: darkSecondary,
            destructive: "#F2B8B5", focus: "#A9A9F5", separator: "#3A3541"
        )
        return ThemePalette(id: id, light: light, dark: dark)
    }

    /// Default theme from the spec.
    static let strawberryMilk = make(id: .strawberryMilk, background: "#FFF8F5", accent: "#E8A9B8", accentStrong: "#A3475F", foreground: "#332D3A", secondary: "#615966")
    static let matcha = make(id: .matcha, background: "#F6FAF2", accent: "#B5D3A7", accentStrong: "#4A7341", foreground: "#2D392E", secondary: "#566354")
    static let lavender = make(id: .lavender, background: "#F8F6FD", accent: "#C9BFF0", accentStrong: "#6551AD", foreground: "#312C42", secondary: "#5D5770")
    static let blueberry = make(id: .blueberry, background: "#F4F8FD", accent: "#AFC8EE", accentStrong: "#3B5FA0", foreground: "#25314A", secondary: "#525E77")
    static let peach = make(id: .peach, background: "#FFF7F0", accent: "#F6C3A5", accentStrong: "#9C4F2E", foreground: "#3A2E29", secondary: "#66574E")
}
