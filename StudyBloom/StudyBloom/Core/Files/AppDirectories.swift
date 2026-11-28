import Foundation

/// Locates and prepares Application Support/StudyBloom (spec §5 storage paths).
struct AppDirectories: Sendable {
    let root: URL

    var storeURL: URL { root.appendingPathComponent("StudyBloom.store", isDirectory: false) }

    /// Production location. Creates missing folders; never deletes anything.
    static func production(fileManager: FileManager = .default) throws -> AppDirectories {
        let support = try fileManager.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let directories = AppDirectories(root: support.appendingPathComponent("StudyBloom", isDirectory: true))
        try directories.prepare(fileManager: fileManager)
        return directories
    }

    /// Creates the root and the standard subfolders with file protection where supported.
    func prepare(fileManager: FileManager = .default) throws {
        let folders = [root] + StorageLayout.allFolders.map { root.appendingPathComponent($0, isDirectory: true) }
        for folder in folders {
            try fileManager.createDirectory(at: folder, withIntermediateDirectories: true, attributes: nil)
            #if os(iOS)
            // Readable after first unlock so background flushes can finish; protected before that.
            try? fileManager.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: folder.path)
            #endif
        }
    }

    func url(forRelativePath path: String) throws -> URL {
        try SafeRelativePath.resolve(path, under: root)
    }
}

/// Measures disk usage off the main thread for Settings ▸ Storage.
enum StorageUsageCalculator {
    static func totalBytes(at url: URL) async -> Int64 {
        await Task.detached(priority: .utility) {
            let keys: [URLResourceKey] = [.totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .isRegularFileKey]
            guard let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: keys, options: [], errorHandler: { _, _ in true }) else {
                return 0
            }
            var total: Int64 = 0
            for case let fileURL as URL in enumerator {
                guard let values = try? fileURL.resourceValues(forKeys: Set(keys)), values.isRegularFile == true else { continue }
                total += Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0)
            }
            return total
        }.value
    }
}
