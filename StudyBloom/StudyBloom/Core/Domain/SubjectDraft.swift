import Foundation

/// User input for creating or editing a subject. Validation is pure so it can be unit tested.
struct SubjectDraft: Equatable, Sendable {
    static let maxNameLength = 60
    static let maxSummaryLength = 500

    var name: String
    var iconName: String
    var colorHex: String
    var summary: String

    init(name: String = "", iconName: String = SubjectIconCatalog.defaultIcon, colorHex: String = SubjectColorPalette.defaultHex, summary: String = "") {
        self.name = name
        self.iconName = iconName
        self.colorHex = colorHex
        self.summary = summary
    }

    /// Trims and collapses internal whitespace runs in the name; validates every field.
    func validated() throws -> SubjectDraft {
        let normalizedName = name
            .split(whereSeparator: { $0.isWhitespace || $0.isNewline })
            .joined(separator: " ")
        guard !normalizedName.isEmpty else { throw SubjectValidationError.emptyName }
        guard normalizedName.count <= Self.maxNameLength else { throw SubjectValidationError.nameTooLong(max: Self.maxNameLength) }

        guard let color = RGBColor(hex: colorHex) else { throw SubjectValidationError.invalidColor }
        guard SubjectIconCatalog.isAllowed(iconName) else { throw SubjectValidationError.invalidIcon }

        let normalizedSummary = summary.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalizedSummary.count <= Self.maxSummaryLength else { throw SubjectValidationError.summaryTooLong(max: Self.maxSummaryLength) }

        return SubjectDraft(name: normalizedName, iconName: iconName, colorHex: color.hexString, summary: normalizedSummary)
    }

    /// Case-insensitive comparison. Diacritics are significant in Vietnamese ("Toán" ≠ "Toan").
    static func namesConflict(_ a: String, _ b: String) -> Bool {
        a.compare(b, options: [.caseInsensitive], range: nil, locale: Locale(identifier: "vi_VN")) == .orderedSame
    }
}

enum SubjectValidationError: Error, Equatable {
    case emptyName
    case nameTooLong(max: Int)
    case summaryTooLong(max: Int)
    case invalidColor
    case invalidIcon
    case duplicateName
}

extension SubjectValidationError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .emptyName:
            return String(localized: "Tên môn học không được để trống.")
        case .nameTooLong(let max):
            return String(localized: "Tên môn học tối đa \(max) ký tự.")
        case .summaryTooLong(let max):
            return String(localized: "Mô tả tối đa \(max) ký tự.")
        case .invalidColor:
            return String(localized: "Màu không hợp lệ.")
        case .invalidIcon:
            return String(localized: "Biểu tượng không hợp lệ.")
        case .duplicateName:
            return String(localized: "Đã có môn học đang dùng tên này.")
        }
    }
}

/// SF Symbols offered for subjects (all present in SF Symbols 5+, iPadOS 17+).
enum SubjectIconCatalog {
    static let defaultIcon = "book.closed"

    static let icons: [String] = [
        "book.closed", "books.vertical", "text.book.closed", "character.book.closed",
        "graduationcap", "pencil.and.ruler", "function", "sum",
        "x.squareroot", "atom", "flask", "leaf",
        "globe.asia.australia", "map", "building.columns", "paintpalette",
        "music.note", "theatermasks", "laptopcomputer", "chevron.left.forwardslash.chevron.right",
        "brain.head.profile", "heart.text.square", "chart.bar", "dollarsign.circle",
        "briefcase", "figure.run", "camera", "lightbulb",
        "star", "puzzlepiece",
    ]

    static func isAllowed(_ name: String) -> Bool { icons.contains(name) }
}

/// Pastel fills for subjects. Text drawn on top always uses the dark "onAccent" ink.
enum SubjectColorPalette {
    struct Swatch: Identifiable, Equatable, Sendable {
        let hex: String
        let nameKey: String
        var id: String { hex }
    }

    static let defaultHex = "#E8A9B8"

    static let swatches: [Swatch] = [
        Swatch(hex: "#E8A9B8", nameKey: "Dâu"),
        Swatch(hex: "#DCD6F7", nameKey: "Oải hương"),
        Swatch(hex: "#D5EBDC", nameKey: "Bạc hà"),
        Swatch(hex: "#F8E9B4", nameKey: "Bơ"),
        Swatch(hex: "#D7E7FA", nameKey: "Bầu trời"),
        Swatch(hex: "#F9D5C3", nameKey: "Đào"),
        Swatch(hex: "#C9E4E7", nameKey: "Ngọc"),
        Swatch(hex: "#E9D5F0", nameKey: "Tử đinh hương"),
    ]
}
