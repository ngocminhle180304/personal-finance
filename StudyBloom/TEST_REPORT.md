# Test report

## Phase 1 — 2026-11-28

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
- Sidebar reaches all six sections.
- Create a subject from Home; it appears in Subjects.
- Save is disabled for an empty name.

### Phase 1 gate (spec §6: "build and persistence tests pass")
**Not yet met** — blocked only on running the commands above on macOS. Do not start Phase 2 until this section records a passing run.
