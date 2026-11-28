import XCTest
import SwiftUI
@testable import StudyBloom

final class NavigationTests: XCTestCase {
    /// Spec v2 §1: Home, Subjects, Library, Calendar, Tasks, Japanese Learning, Online Courses, Settings.
    func testSidebarOrderMatchesSpecV2() {
        XCTAssertEqual(AppSection.allCases, [.home, .subjects, .library, .calendar, .tasks, .japanese, .courses, .settings])
    }

    func testKeyboardShortcutsAreUniqueAndSequential() {
        let keys = AppSection.allCases.map { String($0.shortcut.character) }
        XCTAssertEqual(keys, ["1", "2", "3", "4", "5", "6", "7", "8"])
    }

    func testRawValuesAreStableAccessibilityIdentifiers() {
        // UI tests and any persisted "last section" rely on these raw values.
        XCTAssertEqual(AppSection.allCases.map(\.rawValue), ["home", "subjects", "library", "calendar", "tasks", "japanese", "courses", "settings"])
    }
}
