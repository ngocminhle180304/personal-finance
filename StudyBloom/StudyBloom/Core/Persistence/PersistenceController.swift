import Foundation
import SwiftData

enum PersistenceController {
    /// Opens (or creates) the store with the versioned schema and migration plan.
    ///
    /// On failure this throws; callers must show an error and must NOT delete or replace the
    /// store file to "fix" the problem (spec §7: never delete user data to fix migrations).
    static func makeContainer(storeURL: URL) throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = ModelConfiguration("StudyBloom", schema: schema, url: storeURL, allowsSave: true, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, migrationPlan: StudyBloomMigrationPlan.self, configurations: [configuration])
    }

    /// In-memory store for unit tests, UI tests and SwiftUI previews.
    static func makeInMemoryContainer() throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV1.self)
        // Unique name per container so parallel tests/previews never share an in-memory store.
        let configuration = ModelConfiguration("StudyBloom-InMemory-\(UUID().uuidString)", schema: schema, isStoredInMemoryOnly: true, allowsSave: true, groupContainer: .none, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, migrationPlan: StudyBloomMigrationPlan.self, configurations: [configuration])
    }
}
