# CLAUDE.md — StudyBloom

Native iPadOS study app. The product spec is the owner's `StudyBloom_ClaudeCode_Spec.md` (v1.0); this folder's docs track progress against it. The parent repository's `CLAUDE.md` is about an unrelated finance web app — ignore it when working here, and never merge this folder into that repo's `main` (GitHub Pages would publish it).

## Read first
- `IMPLEMENTATION_PLAN.md` — phase status, next phase plan, risk log
- `DECISIONS.md` — why things are the way they are (D-01…)
- `TEST_REPORT.md` — what has actually been verified, and how

## Rules
- One phase at a time; a phase starts only when the owner asks and the previous gate is recorded as passing in `TEST_REPORT.md`.
- Never claim a build/test ran unless it did; record exact commands, Xcode version, destination, results.
- No fake integrations, no invented API responses or credentials, no demo data outside `#if DEBUG` previews (`Features/Shared/PreviewSupport.swift`).
- Never delete or reset user data to fix a migration or build problem. Schema changes = new `SchemaVn` + `MigrationStage`; never edit a shipped schema version.
- Binary data goes in files under `Application Support/StudyBloom` via relative paths (`StorageLayout`, `SafeRelativePath`), never in SwiftData records, never absolute paths.
- Views never write files or SwiftData directly for business operations — go through repositories/services (`SwiftDataSubjectRepository`, later `DrawingStore`, etc.).
- Pure rules (dates, ordering, validation) live in `Core/Domain` with Foundation only, and get unit tests.
- Colours: use `Theme` semantic tokens only. Pastels are fills; text on them uses `onAccent`. Add any new text/background pairing to `ThemeContrastTests`.
- Every user-visible string is Vietnamese in code with an English entry in `Resources/Localizable.xcstrings`.
- Touch targets ≥ 44 pt, SF Symbols with accessibility labels, Dynamic Type fonts (`SBFont`), respect Reduce Motion.
- Unimplemented features: show them disabled with `PhaseBadge`, never as working UI.
- Keep `IMPLEMENTATION_PLAN.md`, `DECISIONS.md`, `TEST_REPORT.md`, `README.md` current at the end of each phase.

## Build
```bash
xcodebuild -project StudyBloom.xcodeproj -scheme StudyBloom -destination 'platform=iOS Simulator,name=<iPad simulator>' build test
```
Xcode 16+ required (synchronized folders: new files under `StudyBloom/`, `StudyBloomTests/`, `StudyBloomUITests/` are included automatically). Fallback: `xcodegen generate` from `project.yml`.

## Test hooks
- `-ui-testing` launch argument → in-memory store + isolated defaults.
- Hosted unit tests auto-detect `XCTestConfigurationFilePath` and use an in-memory store.
