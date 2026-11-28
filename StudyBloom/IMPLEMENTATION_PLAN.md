# StudyBloom — Implementation plan & risk log

Source of truth: `StudyBloom_ClaudeCode_Spec.md` v1.0 (owner-provided). One vertical slice per phase; each phase is built and tested before the next starts. Phases after 1 start only when the owner asks.

## Status

| Phase | Scope | Status |
|---|---|---|
| 1. Foundation | Xcode project, navigation, design system, SwiftData schema V1, Subjects CRUD, real dashboard + empty states, preview-only seed, tests | **Source complete — build/test NOT yet run** (no macOS/Xcode available; see `TEST_REPORT.md`) |
| 2. Notes | Notebook/page CRUD, PencilKit editor, paper templates, autosave, zoom, thumbnails, PDF export | Not started |
| 3. Library/PDF | Import + copy + SHA-256, PDFKit + per-page PencilKit overlays, rotation, annotated export | Not started |
| 4. Tasks | Kanban/list, drag & drop, checklist, filters, local reminders | Not started |
| 5. Calendar | Local events, EventKit read-only external calendars, meeting notes | Not started |
| 6. Polish & reliability | Backup/restore archive, accessibility, error states, signing guide | Not started |
| 7. P1 | Direct OAuth (Graph/Google), extra tools, sync | Requires owner approval |

## Phase 1 — delivered
- **Project**: `StudyBloom.xcodeproj` (Xcode 16 synchronized folders, iPad-only, iPadOS 18), shared scheme with unit + UI test targets; `project.yml` as XcodeGen fallback.
- **Navigation**: `NavigationSplitView` sidebar (Home, Subjects, Library, Calendar, Tasks, Settings), ⌘1…⌘6 shortcuts, per-section `NavigationStack`.
- **Design system**: 5 themes (Strawberry Milk default, Matcha, Lavender, Blueberry, Peach) as hex tokens with light/dark variants; semantic roles (`onAccent`, `accentStrong`, `destructive`, `focus`); WCAG AA verified by unit tests; card/section/empty-state/button components; 8 pt grid, 20 pt card radius, 44 pt touch targets, Dynamic Type fonts.
- **Data**: `SchemaV1` (Subject, Notebook, NotePage, LibraryDocument, StudyTask, ChecklistItem, LocalEvent) + `StudyBloomMigrationPlan`; store at `Application Support/StudyBloom/StudyBloom.store`; storage folders `documents/ notebooks/ annotations/ thumbnails/` created with file protection.
- **Subjects (FR-01 part)**: create/edit (name, icon, color incl. custom, description), validation, duplicate-name guard, archive/restore, permanent delete with impact summary + reassignment (no cascade), search, active/archived filter, detail page with Notes/Documents/Tasks/Schedule tabs backed by real queries.
- **Home**: greeting + date in user time zone, quick actions (working: New Subject; others disabled with phase badge), Today schedule, Due soon, Recent, Subjects grid — all from SwiftData queries with empty states.
- **Settings**: theme, time zone (default Asia/Ho_Chi_Minh), Monday week start, handedness, language (via iPad per-app language), storage usage, privacy statement, version. Later-phase settings are shown as labelled, disabled rows.
- **Domain rules (pure Swift, unit-tested)**: `LocalDate`, `AppCalendar`, `DueDateRules` (date-only vs timed overdue), `TaskStatusRules` (completedAt), `SortPosition`, `EventTimeRules`, `DashboardLogic`, `SafeRelativePath`/`StorageLayout`, `SubjectDraft`, `RGBColor` contrast.
- **Localization**: `Localizable.xcstrings`, Vietnamese source, English translations for all Phase 1 strings.

## Phase 2 plan (Notes) — next
1. `PaperTemplate` value types (blank, ruled, wide ruled, grid, dot, Cornell; A4 portrait/landscape, Letter) drawn in a separate layer under ink.
2. `DrawingStore` protocol + file implementation: atomic write (`Data.write(options: .atomic)` to a staged file then replace), serialization queue, checksum on read, corrupted-file quarantine (never overwrite with empty).
3. `NotebookRepository` (notebook + page CRUD, reorder via `SortPosition`, duplicate, move between subjects, trash).
4. `CanvasHost` (`UIViewRepresentable` around `PKCanvasView` inside a zoomable scroll view; coordinator owns the canvas so SwiftUI redraws never reset the drawing).
5. Toolbar: pen/pencil/marker/eraser/lasso, colours + favourites, 0.5/1/2/4/6 pt presets + slider, undo/redo, stylus-only toggle, `UIPencilInteraction` double-tap/squeeze, handedness placement, focus mode.
6. Autosave: 500 ms debounce, flush on page switch/background, saved/saving/error indicator with retry.
7. Thumbnails + lazy page loading/eviction; PDF export via `UIGraphicsPDFRenderer` (paper + ink).
8. Tests: drawing round-trip, failed-save recovery, corrupted file, page reorder; real-device checklist (stylus, palm rejection).

## Risk log

| # | Risk | Impact | Mitigation |
|---|---|---|---|
| R1 | No macOS/Xcode in the authoring environment; Phase 1 source has never been compiled | Build errors on first open | Conservative APIs, Swift 5 language mode, XcodeGen fallback, exact steps in `TEST_REPORT.md`; owner (or a Mac session) must build before Phase 2 |
| R2 | Hand-written `project.pbxproj` (objectVersion 77) may not open in older Xcode | Project won't load | Requires Xcode 16+; `project.yml` regenerates it |
| R3 | SwiftData schema evolution | Data loss on migration | Versioned schemas only; never edit `SchemaV1` in place; never delete the store on failure (startup error screen instead) |
| R4 | PencilKit drawing reset on SwiftUI redraw / gesture conflicts (Phase 2) | Lost ink, bad UX | Coordinator-owned canvas, real-device testing with Apple Pencil, explicit finger-drawing toggle |
| R5 | PDF coordinate/rotation bugs (Phase 3) | Misaligned ink | Canonical page geometry per page, rotated-PDF fixtures, reopen exports outside the app |
| R6 | EventKit duplicates/identifier churn (Phase 5) | Duplicate meetings | Identity = calendar + event id + occurrence start; refresh by interval, not append |
| R7 | Free Personal Team signing expires after 7 days | App stops launching | Documented in README; re-sign/reinstall; data stays in the app container as long as the app is not deleted |
| R8 | Repository location: built inside the `personal-finance` repo on a feature branch | Wrong home for the project; would be published by GitHub Pages if merged to `main` | Self-contained `StudyBloom/` folder; recommend moving to its own repository (see `DECISIONS.md` D-01) |
