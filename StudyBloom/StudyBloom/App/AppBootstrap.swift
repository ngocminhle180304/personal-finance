import Foundation
import SwiftData
import SwiftUI

/// Dependencies created once at launch.
struct AppEnvironment {
    let container: ModelContainer
    let settings: SettingsStore
    let directories: AppDirectories
}

enum AppBootstrap {
    case ready(AppEnvironment)
    case failed(String)

    /// Launch arguments understood by the app (tests only; no demo data in production).
    enum LaunchArgument {
        /// UI tests: in-memory store and isolated, cleared preferences.
        static let uiTesting = "-ui-testing"
    }

    static var isRunningUnitTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    static var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains(LaunchArgument.uiTesting)
    }

    @MainActor
    static func start() -> AppBootstrap {
        do {
            if isUITesting || isRunningUnitTests {
                let suiteName = "StudyBloom.tests"
                let defaults = UserDefaults(suiteName: suiteName) ?? .standard
                defaults.removePersistentDomain(forName: suiteName)
                let temp = FileManager.default.temporaryDirectory.appendingPathComponent("StudyBloom-tests-\(UUID().uuidString)", isDirectory: true)
                let directories = AppDirectories(root: temp)
                try directories.prepare()
                return .ready(AppEnvironment(
                    container: try PersistenceController.makeInMemoryContainer(),
                    settings: SettingsStore(defaults: defaults),
                    directories: directories
                ))
            }
            let directories = try AppDirectories.production()
            let container = try PersistenceController.makeContainer(storeURL: directories.storeURL)
            return .ready(AppEnvironment(container: container, settings: SettingsStore(), directories: directories))
        } catch {
            return .failed(String(describing: error))
        }
    }
}

extension EnvironmentValues {
    @Entry var appDirectories: AppDirectories? = nil
}
