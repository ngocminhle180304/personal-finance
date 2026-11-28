import XCTest
@testable import StudyBloom

final class LocalDateTests: XCTestCase {
    func testParsesStrictISO() {
        XCTAssertEqual(LocalDate(isoString: "2026-11-28"), LocalDate(year: 2026, month: 11, day: 28))
        XCTAssertNil(LocalDate(isoString: "2026-2-28"))
        XCTAssertNil(LocalDate(isoString: "2026-02-30"))
        XCTAssertNil(LocalDate(isoString: "abcd-ef-gh"))
        XCTAssertNil(LocalDate(isoString: ""))
        XCTAssertNotNil(LocalDate(isoString: "2028-02-29"))
        XCTAssertNil(LocalDate(isoString: "2027-02-29"))
    }

    func testRoundTripAndOrdering() throws {
        let date = try XCTUnwrap(LocalDate(isoString: "2026-01-05"))
        XCTAssertEqual(date.isoString, "2026-01-05")
        XCTAssertTrue(date < date.adding(days: 1))
        XCTAssertEqual(date.adding(days: 27).isoString, "2026-02-01")
        XCTAssertEqual(date.adding(days: -5).isoString, "2025-12-31")
    }

    func testCodableUsesISOString() throws {
        let date = try XCTUnwrap(LocalDate(isoString: "2026-03-09"))
        let data = try JSONEncoder().encode([date])
        XCTAssertEqual(String(data: data, encoding: .utf8), "[\"2026-03-09\"]")
        XCTAssertEqual(try JSONDecoder().decode([LocalDate].self, from: data), [date])
        XCTAssertThrowsError(try JSONDecoder().decode([LocalDate].self, from: Data("[\"2026-13-01\"]".utf8)))
    }

    func testLocalDayDependsOnTimeZone() {
        // 2026-11-28 18:30 UTC is already 2026-11-29 in Ho Chi Minh City (UTC+7).
        let instant = Date(timeIntervalSince1970: 1_795_890_600)
        let hcm = AppCalendar.make(timeZoneID: "Asia/Ho_Chi_Minh")
        let utc = AppCalendar.make(timeZoneID: "UTC")
        XCTAssertEqual(LocalDate(date: instant, calendar: utc).isoString, "2026-11-28")
        XCTAssertEqual(LocalDate(date: instant, calendar: hcm).isoString, "2026-11-29")
    }
}

final class AppCalendarTests: XCTestCase {
    func testDefaultsAndFallback() {
        let calendar = AppCalendar.make(timeZoneID: "Not/AZone")
        XCTAssertEqual(calendar.timeZone.identifier, "Asia/Ho_Chi_Minh")
        XCTAssertEqual(calendar.firstWeekday, 2)
        XCTAssertEqual(calendar.identifier, .gregorian)
    }

    func testWeekStartsMonday() throws {
        let calendar = AppCalendar.make(timeZoneID: "Asia/Ho_Chi_Minh")
        // Saturday 2026-11-28 12:00 local.
        let saturday = try XCTUnwrap(LocalDate(isoString: "2026-11-28")).startOfDay(in: calendar).addingTimeInterval(12 * 3600)
        let week = AppCalendar.weekInterval(containing: saturday, calendar: calendar)
        XCTAssertEqual(LocalDate(date: week.start, calendar: calendar).isoString, "2026-11-23")
        XCTAssertEqual(calendar.component(.weekday, from: week.start), 2)
    }

    func testDayIntervalAcrossDSTIsLocalDay() throws {
        // Europe/Berlin springs forward on 2026-03-29: that local day is 23 hours long.
        let calendar = AppCalendar.make(timeZoneID: "Europe/Berlin")
        let noon = try XCTUnwrap(LocalDate(isoString: "2026-03-29")).startOfDay(in: calendar).addingTimeInterval(12 * 3600)
        XCTAssertEqual(AppCalendar.dayInterval(containing: noon, calendar: calendar).duration, 23 * 3600)
    }

    func testDayPart() throws {
        let calendar = AppCalendar.make(timeZoneID: "Asia/Ho_Chi_Minh")
        let start = try XCTUnwrap(LocalDate(isoString: "2026-11-28")).startOfDay(in: calendar)
        XCTAssertEqual(DayPart.of(start.addingTimeInterval(8 * 3600), calendar: calendar), .morning)
        XCTAssertEqual(DayPart.of(start.addingTimeInterval(14 * 3600), calendar: calendar), .afternoon)
        XCTAssertEqual(DayPart.of(start.addingTimeInterval(21 * 3600), calendar: calendar), .evening)
        XCTAssertEqual(DayPart.of(start.addingTimeInterval(2 * 3600), calendar: calendar), .evening)
    }
}

final class DueDateRulesTests: XCTestCase {
    private let calendar = AppCalendar.make(timeZoneID: "Asia/Ho_Chi_Minh")

    private func local(_ iso: String, hour: Double = 0) throws -> Date {
        try XCTUnwrap(LocalDate(isoString: iso)).startOfDay(in: calendar).addingTimeInterval(hour * 3600)
    }

    func testDateOnlyBecomesOverdueAfterLocalDayEnds() throws {
        let due = TaskDue.dateOnly(try XCTUnwrap(LocalDate(isoString: "2026-11-28")))
        XCTAssertFalse(DueDateRules.isOverdue(due, status: .todo, now: try local("2026-11-28", hour: 23.99), calendar: calendar))
        XCTAssertTrue(DueDateRules.isOverdue(due, status: .todo, now: try local("2026-11-29"), calendar: calendar))
    }

    func testDateOnlyOverdueUsesConfiguredTimeZone() throws {
        let due = TaskDue.dateOnly(try XCTUnwrap(LocalDate(isoString: "2026-11-28")))
        // 2026-11-28 18:00 UTC = 2026-11-29 01:00 in HCM → overdue in HCM, not yet in UTC.
        let instant = try XCTUnwrap(LocalDate(isoString: "2026-11-28")).startOfDay(in: AppCalendar.make(timeZoneID: "UTC")).addingTimeInterval(18 * 3600)
        XCTAssertTrue(DueDateRules.isOverdue(due, status: .todo, now: instant, calendar: calendar))
        XCTAssertFalse(DueDateRules.isOverdue(due, status: .todo, now: instant, calendar: AppCalendar.make(timeZoneID: "UTC")))
    }

    func testTimedOverdueAndDoneNeverOverdue() throws {
        let dueAt = try local("2026-11-28", hour: 9)
        XCTAssertFalse(DueDateRules.isOverdue(.timed(dueAt), status: .inProgress, now: dueAt, calendar: calendar))
        XCTAssertTrue(DueDateRules.isOverdue(.timed(dueAt), status: .inProgress, now: dueAt.addingTimeInterval(1), calendar: calendar))
        XCTAssertFalse(DueDateRules.isOverdue(.timed(dueAt), status: .done, now: dueAt.addingTimeInterval(86_400), calendar: calendar))
        XCTAssertFalse(DueDateRules.isOverdue(.none, status: .todo, now: dueAt, calendar: calendar))
    }

    func testTaskDueFromStoredFields() throws {
        let instant = Date(timeIntervalSince1970: 0)
        XCTAssertEqual(TaskDue(dueAt: instant, dueLocalDateISO: "2026-01-01"), .timed(instant))
        XCTAssertEqual(TaskDue(dueAt: nil, dueLocalDateISO: "2026-01-01"), .dateOnly(try XCTUnwrap(LocalDate(isoString: "2026-01-01"))))
        XCTAssertEqual(TaskDue(dueAt: nil, dueLocalDateISO: "garbage"), TaskDue.none)
    }

    func testCompletedAtTransitions() {
        let now = Date(timeIntervalSince1970: 1000)
        let earlier = Date(timeIntervalSince1970: 10)
        XCTAssertEqual(TaskStatusRules.completedAt(from: .todo, to: .done, previous: nil, now: now), now)
        XCTAssertNil(TaskStatusRules.completedAt(from: .done, to: .inProgress, previous: earlier, now: now))
        XCTAssertEqual(TaskStatusRules.completedAt(from: .done, to: .done, previous: earlier, now: now), earlier)
        XCTAssertNil(TaskStatusRules.completedAt(from: .backlog, to: .todo, previous: nil, now: now))
    }
}

final class DashboardLogicTests: XCTestCase {
    private let calendar = AppCalendar.make(timeZoneID: "Asia/Ho_Chi_Minh")

    private func day(_ iso: String) -> LocalDate { LocalDate(isoString: iso)! }
    private func at(_ iso: String, _ hour: Double) -> Date { day(iso).startOfDay(in: calendar).addingTimeInterval(hour * 3600) }

    private func task(_ title: String, _ due: TaskDue, status: TaskStatus = .todo, priority: TaskPriority = .normal) -> TaskSnapshot {
        TaskSnapshot(id: UUID(), title: title, subjectID: nil, status: status, priority: priority, due: due, sortPosition: 0)
    }

    func testDueSoonFiltersAndSorts() {
        let now = at("2026-11-28", 10)
        let tasks = [
            task("later", .dateOnly(day("2026-12-20"))),
            task("overdue", .dateOnly(day("2026-11-20"))),
            task("done", .dateOnly(day("2026-11-28")), status: .done),
            task("today-dateonly", .dateOnly(day("2026-11-28"))),
            task("today-timed", .timed(at("2026-11-28", 15))),
            task("no-due", .none),
            task("in-7-days", .dateOnly(day("2026-12-05"))),
            task("in-8-days", .dateOnly(day("2026-12-06"))),
        ]
        let titles = DashboardLogic.dueSoon(tasks, now: now, calendar: calendar).map(\.title)
        XCTAssertEqual(titles, ["overdue", "today-timed", "today-dateonly", "in-7-days"])
    }

    func testDueSoonPriorityBreaksTies() {
        let now = at("2026-11-28", 10)
        let due = TaskDue.dateOnly(day("2026-11-29"))
        let titles = DashboardLogic.dueSoon([task("low", due, priority: .low), task("high", due, priority: .high)], now: now, calendar: calendar).map(\.title)
        XCTAssertEqual(titles, ["high", "low"])
    }

    func testTodaysEvents() {
        let now = at("2026-11-28", 10)
        func event(_ title: String, _ timing: EventSnapshot.Timing) -> EventSnapshot {
            EventSnapshot(id: UUID(), title: title, subjectID: nil, timing: timing)
        }
        let events = [
            event("tomorrow", .timed(start: at("2026-11-29", 9), end: at("2026-11-29", 10))),
            event("afternoon", .timed(start: at("2026-11-28", 14), end: at("2026-11-28", 15))),
            event("overnight", .timed(start: at("2026-11-27", 22), end: at("2026-11-28", 1))),
            event("allday-today", .allDay(start: day("2026-11-28"), endExclusive: day("2026-11-29"))),
            event("allday-yesterday", .allDay(start: day("2026-11-27"), endExclusive: day("2026-11-28"))),
            event("ends-at-midnight", .timed(start: at("2026-11-27", 23), end: at("2026-11-28", 0))),
        ]
        let titles = DashboardLogic.todaysEvents(events, now: now, calendar: calendar).map(\.title)
        XCTAssertEqual(titles, ["allday-today", "overnight", "afternoon"])
    }

    func testEventValidation() {
        XCTAssertThrowsError(try EventTimeRules.validateTimed(start: Date(timeIntervalSince1970: 10), end: Date(timeIntervalSince1970: 5)))
        XCTAssertNoThrow(try EventTimeRules.validateTimed(start: Date(timeIntervalSince1970: 10), end: Date(timeIntervalSince1970: 10)))
        XCTAssertThrowsError(try EventTimeRules.validateAllDay(start: day("2026-11-28"), endExclusive: day("2026-11-28")))
        XCTAssertNoThrow(try EventTimeRules.validateAllDay(start: day("2026-11-28"), endExclusive: day("2026-11-29")))
    }
}

final class SortPositionTests: XCTestCase {
    func testAppendPrependBetween() {
        XCTAssertEqual(SortPosition.appended(after: nil), 1024)
        XCTAssertEqual(SortPosition.appended(after: 2048), 3072)
        XCTAssertEqual(SortPosition.between(1024, 2048), 1536)
        XCTAssertEqual(SortPosition.between(nil, 1024), 0)
        XCTAssertEqual(SortPosition.between(nil, nil), 1024)
        XCTAssertNil(SortPosition.between(1.0, 1.0 + 1e-7))
    }

    func testRepeatedInsertionEventuallyRequestsRebalance() {
        var lower = 1024.0
        let upper = 2048.0
        var iterations = 0
        while let mid = SortPosition.between(lower, upper) {
            lower = mid
            iterations += 1
            XCTAssertLessThan(iterations, 200)
        }
        XCTAssertEqual(SortPosition.rebalanced(count: 3), [1024, 2048, 3072])
        XCTAssertEqual(SortPosition.rebalanced(count: 0), [])
    }
}

final class SafeRelativePathTests: XCTestCase {
    func testRejectsUnsafePaths() {
        for bad in ["", "/etc/passwd", "~/x", "../x", "a/../../b", "a/./b", "a//b", "a\\b", "a/\u{0}b", "a/"] {
            XCTAssertThrowsError(try SafeRelativePath.validate(bad), "should reject \(bad.debugDescription)")
        }
    }

    func testResolvesInsideBase() throws {
        let base = URL(fileURLWithPath: "/StudyBloomRoot", isDirectory: true)
        let url = try SafeRelativePath.resolve("notebooks/A/B.drawing", under: base)
        XCTAssertEqual(url.path, "/StudyBloomRoot/notebooks/A/B.drawing")
    }

    func testLayoutPathsAreValidAndRelative() throws {
        let id = UUID()
        let page = UUID()
        for path in [
            StorageLayout.documentOriginal(documentID: id, fileExtension: "PDF"),
            StorageLayout.notebookPageDrawing(notebookID: id, pageID: page),
            StorageLayout.annotationDrawing(documentID: id, inkPageID: page),
            StorageLayout.thumbnail(ownerID: id),
        ] {
            XCTAssertNoThrow(try SafeRelativePath.validate(path))
        }
        XCTAssertTrue(StorageLayout.documentOriginal(documentID: id, fileExtension: "PDF").hasSuffix("/original.pdf"))
        XCTAssertEqual(StorageLayout.sanitizedExtension("../p d.f"), "pdf")
    }
}

final class SubjectDraftTests: XCTestCase {
    func testNormalizesAndValidates() throws {
        let draft = SubjectDraft(name: "  Giải   tích\n1 ", iconName: "function", colorHex: "dcd6f7", summary: "  Học kỳ  ")
        let valid = try draft.validated()
        XCTAssertEqual(valid.name, "Giải tích 1")
        XCTAssertEqual(valid.colorHex, "#DCD6F7")
        XCTAssertEqual(valid.summary, "Học kỳ")
    }

    func testRejectsInvalidInput() {
        XCTAssertThrowsError(try SubjectDraft(name: "   ").validated()) { XCTAssertEqual($0 as? SubjectValidationError, .emptyName) }
        XCTAssertThrowsError(try SubjectDraft(name: String(repeating: "a", count: 61)).validated()) {
            XCTAssertEqual($0 as? SubjectValidationError, .nameTooLong(max: 60))
        }
        XCTAssertThrowsError(try SubjectDraft(name: "A", colorHex: "#GGGGGG").validated()) { XCTAssertEqual($0 as? SubjectValidationError, .invalidColor) }
        XCTAssertThrowsError(try SubjectDraft(name: "A", iconName: "not.a.symbol").validated()) { XCTAssertEqual($0 as? SubjectValidationError, .invalidIcon) }
    }

    func testVietnameseNameConflicts() {
        XCTAssertTrue(SubjectDraft.namesConflict("Toán", "TOÁN"))
        XCTAssertFalse(SubjectDraft.namesConflict("Toán", "Toan"))
        XCTAssertTrue(SubjectDraft.namesConflict("Lịch sử", "lịch sử"))
    }
}

final class ThemeContrastTests: XCTestCase {
    private func ratio(_ a: String, _ b: String) throws -> Double {
        RGBColor.contrastRatio(try XCTUnwrap(RGBColor(hex: a)), try XCTUnwrap(RGBColor(hex: b)))
    }

    func testHexParsing() throws {
        XCTAssertEqual(RGBColor(hex: "#ffffff")?.hexString, "#FFFFFF")
        XCTAssertEqual(RGBColor(hex: "E8A9B8")?.hexString, "#E8A9B8")
        XCTAssertNil(RGBColor(hex: "#FFF"))
        XCTAssertNil(RGBColor(hex: "#12345G"))
        XCTAssertEqual(try ratio("#000000", "#FFFFFF"), 21, accuracy: 0.01)
    }

    /// WCAG AA (4.5:1) for every text/background pairing the design system allows.
    func testAllThemesMeetAAContrast() throws {
        for palette in ThemePalette.all {
            for (appearance, t) in [("light", palette.light), ("dark", palette.dark)] {
                let pairs: [(String, String, String)] = [
                    ("foreground/background", t.foreground, t.background),
                    ("foreground/surface", t.foreground, t.surface),
                    ("secondary/background", t.secondary, t.background),
                    ("secondary/surface", t.secondary, t.surface),
                    ("onAccent/accent", t.onAccent, t.accent),
                    ("onAccent/butter(light)", palette.light.onAccent, palette.light.butter),
                    ("accentStrong/background", t.accentStrong, t.background),
                    ("accentStrong/surface", t.accentStrong, t.surface),
                    ("destructive/surface", t.destructive, t.surface),
                    ("destructive/background", t.destructive, t.background),
                ]
                for (name, fg, bg) in pairs {
                    let value = try ratio(fg, bg)
                    XCTAssertGreaterThanOrEqual(value, 4.5, "\(palette.id) \(appearance) \(name) = \(value)")
                }
            }
        }
    }

    func testSubjectSwatchesKeepInkReadable() throws {
        for swatch in SubjectColorPalette.swatches {
            XCTAssertGreaterThanOrEqual(try ratio(ThemePalette.strawberryMilk.light.onAccent, swatch.hex), 4.5, swatch.hex)
        }
    }

    func testDefaultThemeMatchesSpec() {
        let t = ThemePalette.strawberryMilk.light
        XCTAssertEqual(t.background, "#FFF8F5")
        XCTAssertEqual(t.surface, "#FFFFFF")
        XCTAssertEqual(t.accent, "#E8A9B8")
        XCTAssertEqual(t.lavender, "#DCD6F7")
        XCTAssertEqual(t.mint, "#D5EBDC")
        XCTAssertEqual(t.butter, "#F8E9B4")
        XCTAssertEqual(t.sky, "#D7E7FA")
        XCTAssertEqual(t.foreground, "#332D3A")
        XCTAssertEqual(t.secondary, "#615966")
    }
}
