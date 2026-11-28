import Foundation

enum SafeRelativePathError: Error, Equatable {
    case empty
    case absolute
    case traversal
    case invalidCharacter
    case tooLong
    case escapesBase
}

/// Binary files are referenced by relative paths under the app's storage root, never by
/// absolute paths (container paths change between installs and restores).
enum SafeRelativePath {
    static let maxLength = 1024

    /// Rejects absolute paths, `.`/`..` components, empty components, backslashes and control characters.
    static func validate(_ path: String) throws -> String {
        guard !path.isEmpty else { throw SafeRelativePathError.empty }
        guard path.utf8.count <= maxLength else { throw SafeRelativePathError.tooLong }
        guard !path.hasPrefix("/"), !path.hasPrefix("~") else { throw SafeRelativePathError.absolute }
        guard !path.contains("\\"),
              !path.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) })
        else { throw SafeRelativePathError.invalidCharacter }
        let components = path.split(separator: "/", omittingEmptySubsequences: false)
        for component in components {
            if component.isEmpty { throw SafeRelativePathError.invalidCharacter }
            if component == "." || component == ".." { throw SafeRelativePathError.traversal }
        }
        return path
    }

    /// Resolves a validated relative path under `base` and double-checks containment.
    static func resolve(_ path: String, under base: URL) throws -> URL {
        let valid = try validate(path)
        let root = base.standardizedFileURL
        let resolved = root.appendingPathComponent(valid, isDirectory: false).standardizedFileURL
        let rootPath = root.path.hasSuffix("/") ? root.path : root.path + "/"
        guard resolved.path.hasPrefix(rootPath) else { throw SafeRelativePathError.escapesBase }
        return resolved
    }
}

/// Canonical relative locations inside Application Support/StudyBloom (spec §5).
enum StorageLayout {
    static let documentsFolder = "documents"
    static let notebooksFolder = "notebooks"
    static let annotationsFolder = "annotations"
    static let thumbnailsFolder = "thumbnails"

    static var allFolders: [String] { [documentsFolder, notebooksFolder, annotationsFolder, thumbnailsFolder] }

    static func documentOriginal(documentID: UUID, fileExtension: String) -> String {
        let ext = sanitizedExtension(fileExtension)
        return "\(documentsFolder)/\(documentID.uuidString)/original\(ext.isEmpty ? "" : "." + ext)"
    }

    static func notebookPageDrawing(notebookID: UUID, pageID: UUID) -> String {
        "\(notebooksFolder)/\(notebookID.uuidString)/\(pageID.uuidString).drawing"
    }

    static func annotationDrawing(documentID: UUID, inkPageID: UUID) -> String {
        "\(annotationsFolder)/\(documentID.uuidString)/\(inkPageID.uuidString).drawing"
    }

    static func thumbnail(ownerID: UUID) -> String {
        "\(thumbnailsFolder)/\(ownerID.uuidString).png"
    }

    /// Lowercased ASCII alphanumerics only, max 10 characters.
    static func sanitizedExtension(_ raw: String) -> String {
        let filtered = raw.lowercased().unicodeScalars.filter { $0.isASCII && CharacterSet.alphanumerics.contains($0) }
        return String(String.UnicodeScalarView(filtered.prefix(10)))
    }
}
