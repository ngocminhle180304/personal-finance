# Test report

## Phase 1 — v2 update — 2026-11-28 (second session)

### Changes under test
- Navigation now has 8 sections (Japanese Learning, Online Courses added) and ⌘1…⌘8.
- Settings gained disabled rows for Japanese goals/review reminder (phase 7) and Google Classroom (phase 9); privacy wording updated.
- New `NavigationTests` (3 unit tests); UI sidebar test covers all 8 sections.

### Environment
Same as below: Linux container, no macOS/Xcode/Swift, no Mac attached (checked again this session). **Nothing was compiled or run.**

### Verified here
| Check | Result |
|---|---|
| `Localizable.xcstrings` valid JSON, 137 keys, all translated to English | Pass |
| Every non-ASCII string literal used in UI code has a catalog key (script); only preview seed data, a comment and a non-localized time range are outside the catalog, by design | Pass |
| `project.pbxproj` unchanged (synchronized folders pick up `NavigationTests.swift` automatically) | n/a |

### Gate status
Phase 1 gate (**build + persistence tests pass**) still **not met**. Totals now: 44 unit tests, 3 UI tests, none run.

---

## Phase 1 — 2026-11-28 (first session)

### Environment actually used
- Linux container (Ubuntu 24.04, x86_64). **No macOS, no Xcode, no Swift compiler, no simulator, no iPad.**
- An attempt to fetch a Linux Swift toolchain was blocked (download.swift.org not reachable; running an unverified extracted toolchain was not permitted). No Mac was attached to the session.

### What was verified here
| Check | Result |
|---|---|
| `project.pbxproj`: balanced braces/parentheses; every object ID referenced is defined (37/37) | Pass (Python script) |
| `StudyBloom.xcscheme` is well-formed XML | Pass |
| `Localizable.xcstrings` is valid JSON; 128 keys, all with English translations | Pass |
| Theme palettes meet WCAG AA (≥ 4.5:1) for every allowed text/background pair, light and dark | Pass (computed in Python with the same formula as `RGBColor`; lowest pair 5.20:1 Matcha `accentStrong` on background) |
| Date fixtures in tests (e.g. 1 795 890 600 = 2026-11-28 18:30 UTC = 2026-11-29 01:30 ICT; 2026-11-28 is a Saturday; Berlin DST on 2026-03-29) | Pass (Python) |

### What was NOT verified — must be run on a Mac
- **The project has never been compiled.** Expect possible small compile fixes on first build.
- Unit tests (`StudyBloomTests`, 41 test methods) and UI tests (`StudyBloomUITests`, 3 test methods) have **not been run**.
- No simulator or device run; no screenshots exist; no accessibility (VoiceOver/Dynamic Type) pass; no performance measurement.

### Commands to run (Xcode 16 or newer)
```bash
cd StudyBloom
xcodebuild -list -project StudyBloom.xcodeproj
xcrun simctl list devices available | grep -i ipad
xcodebuild -project StudyBloom.xcodeproj -scheme StudyBloom \
  -destination 'platform=iOS Simulator,name=iPad Air 11-inch (M3)' \
  build test | tee build.log
```
Replace the simulator name with one printed by `simctl` (any iPad running iPadOS 18+). Record the Xcode version (`xcodebuild -version`), simulator, pass/fail counts and any failures below.

### Test inventory
Unit (`StudyBloomTests`):
- `NavigationTests` — sidebar order matches spec v2, ⌘1…⌘8 unique, stable raw values (added in v2 update).
- `LocalDateTests` — strict ISO parsing, invalid dates, leap years, day arithmetic, Codable as string, local day depends on time zone.
- `AppCalendarTests` — default/fallback zone, Monday week start, 23-hour DST day, greeting day part.
- `DueDateRulesTests` — date-only overdue only after local day ends, time-zone dependence, timed overdue, Done never overdue, stored-field mapping, completedAt transitions.
- `DashboardLogicTests` — due-soon window/sort/priority tie-break, today's events (overnight, all-day exclusive end, zero-overlap at midnight), event validation.
- `SortPositionTests` — append/prepend/midpoint, rebalance trigger.
- `SafeRelativePathTests` — traversal/absolute/backslash/control characters rejected, resolution under base, layout paths valid.
- `SubjectDraftTests` — normalization, validation errors, Vietnamese case/diacritic conflict rules.
- `ThemeContrastTests` — hex parsing, AA contrast for all themes and subject swatches, default theme equals spec tokens.
- `SubjectRepositoryTests` — create/order/duplicates, update timestamps, archive keeps linked tasks, restore clash, delete reassigns (no cascade), delete unassigns, invalid targets rejected.
- `PersistenceRelaunchTests` — subjects and task fields survive closing and reopening an on-disk store; storage folders created.
- `SettingsStoreTests` — defaults, persistence, invalid time zone ignored, corrupt stored values fall back.

UI (`StudyBloomUITests`, in-memory store via `-ui-testing`):
- Sidebar reaches all eight sections (v2).
- Create a subject from Home; it appears in Subjects.
- Save is disabled for an empty name.

### Phase 1 gate (spec §6: "build and persistence tests pass")
**Not yet met** — blocked only on running the commands above on macOS. Do not start Phase 2 until this section records a passing run.

## Planned tests for v2 learning phases (not written yet)
- **Phase 7**: Japanese normalization (NFC, width, kana folding for search keys, original surface preserved); duplicate suggestion vs distinct senses; CSV import/export round-trip with Japanese/Vietnamese UTF-8, BOM, quotes, newlines, mapping errors; SRS fixed-clock transitions for every rating/stage, next-due across time-zone/day boundaries and DST, skipped days, idempotent duplicate taps, relaunch; progress definitions (words learned, streak) with zero-data new user; v1→vN migration keeps all Phase 1–6 records; Mazii link builder never calls a network API.
- **Phase 8**: dataset manifest checksum and licence fields; path order/count (学 = 8 strokes, Japanese variant); parser rejects non-allowlisted SVG content; practice ink coordinates stable after rotation/reopen; worksheet PDF page count/layout; missing-character state; physical-stylus checklist.
- **Phase 9**: Classroom mapping from recorded *real* responses captured with consent (never invented); pagination merge; two syncs → no duplicate tasks/materials; partial failure/403/offline never deletes; UTC timed vs date-only deadlines; reminder scheduling/rescheduling/cancel on submission; local Done does not change remote state; revoked/expired auth; progress denominators; real student account end-to-end (otherwise recorded as **unverified**).
