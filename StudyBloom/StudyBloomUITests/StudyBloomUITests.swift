import XCTest

/// Runs against an in-memory store (`-ui-testing`), so it never touches real data.
final class StudyBloomUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        app = XCUIApplication()
        app.launchArguments += ["-ui-testing", "-AppleLanguages", "(vi)", "-AppleLocale", "vi_VN"]
        app.launch()
    }

    func testSidebarNavigatesToAllEightSections() {
        for id in ["home", "subjects", "library", "calendar", "tasks", "japanese", "courses", "settings"] {
            let item = app.buttons["sidebar.\(id)"].firstMatch.exists ? app.buttons["sidebar.\(id)"].firstMatch : app.cells["sidebar.\(id)"].firstMatch
            XCTAssertTrue(item.waitForExistence(timeout: 5), "missing sidebar item \(id)")
            item.tap()
        }
    }

    func testCreateSubjectFromHomeAppearsInSubjects() {
        let newSubject = app.buttons["home.newSubject"]
        XCTAssertTrue(newSubject.waitForExistence(timeout: 5))
        newSubject.tap()

        let name = app.textFields["subjectEditor.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Giải tích 1")
        app.buttons["subjectEditor.save"].tap()

        let subjects = app.buttons["sidebar.subjects"].firstMatch.exists ? app.buttons["sidebar.subjects"].firstMatch : app.cells["sidebar.subjects"].firstMatch
        subjects.tap()
        XCTAssertTrue(app.buttons["subject.tile.Giải tích 1"].waitForExistence(timeout: 5))
    }

    func testEmptyNameCannotBeSaved() {
        let newSubject = app.buttons["home.newSubject"]
        XCTAssertTrue(newSubject.waitForExistence(timeout: 5))
        newSubject.tap()
        let save = app.buttons["subjectEditor.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled)
    }
}
