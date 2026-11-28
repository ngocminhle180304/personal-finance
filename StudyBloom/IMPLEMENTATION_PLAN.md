# StudyBloom — Implementation plan, gap analysis & risk log

Source of truth: `StudyBloom_ClaudeCode_Spec_v2.md` (v2.0, owner-provided 2026-11-28), which supersedes v1.0. One vertical slice per phase; a phase starts only after the previous gate is recorded as passing in `TEST_REPORT.md` and the owner asks for it.

## Status

| Phase | Scope (spec v2 §6) | Status |
|---|---|---|
| 1. Foundation | Xcode app, navigation, design system, SwiftData schemas, Subjects CRUD, real dashboard + empty states, preview-only seed | **Source complete and updated for v2 — gate NOT met** (never compiled; no Mac available). Earliest incomplete phase. |
| 2. Notes | Notebook/page CRUD, PencilKit editor, templates, autosave, zoom, export | Not started |
| 3. Library/PDF | Import/copy/hash, per-page ink overlays, rotation, annotated export | Not started |
| 4. Tasks | Kanban/list/filter, cross-view state, local reminders | Not started |
| 5. Calendar | Local events, EventKit read-only, meeting notes | Not started |
| 6. Polish & reliability | Backup/restore, accessibility, offline/error states, signing guide | Not started |
| 7. Japanese vocabulary | Learning profile, vocabulary, Mazii link-out, decks, SRS review, progress | Not started (**new in v2**) |
| 8. Kanji Studio | KanjiVG pipeline, stroke animation, 4 practice modes, worksheets | Not started (**new in v2**) |
| 9. Online Courses | Manual courses, then read-only Google Classroom sync, assignments → Tasks/Calendar, materials → Library | Not started (**new in v2**) |
| 10. Learning polish | Backup/migration of learning data, cross-module links, progress accuracy | Not started (**new in v2**) |
| 11. P1 | Official Mazii API (if authorized), licensed dictionaries, heuristic Kanji feedback, other OAuth, sync | Requires owner approval |

### Gate audit (2026-11-28)
- Phase 1 gate "build and persistence tests pass": **not met**. The code has never been compiled; no macOS/Xcode/Swift toolchain was available in either session, and no Mac was attached. No later phase may start until this gate is recorded as passing.
- Therefore the earliest incomplete approved phase is still **Phase 1**. This session updated Phase 1 to the v2 scope (below) and did not start Phases 2–11.

## Gap analysis: existing code vs spec v2

Legend: ✅ satisfied by existing code · 🔧 changed in this session · 📅 scheduled for a later phase · ⚠️ needs owner input

### Product scope & navigation (§1, §2)
| v2 requirement | Before this session | Action |
|---|---|---|
| 8 sections: Home, Subjects, Library, Calendar, Tasks, **Japanese Learning**, **Online Courses**, Settings | 6 sections | 🔧 Added `japanese` and `courses` to `AppSection` (sidebar, ⌘1…⌘8, honest "phase 7 / phase 9" screens); UI test covers all 8; new `NavigationTests` |
| No StudyBloom account; external Google OAuth only for Classroom | Privacy text said "no accounts" | 🔧 Wording now "no StudyBloom account"; Settings explains Google sign-in is read-only and is not a StudyBloom login |
| Design system (pastel, rounded, tokens, contrast) | ✅ unchanged in v2 | ✅ reused; 📅 Phase 7 adds rating colours (Again/Hard/Good/Easy) as semantic tokens with contrast tests; Phase 8 renders Kanji with a Japanese locale so Han glyphs use Japanese forms |
| Settings: learning goals, review reminder, external accounts | — | 🔧 Rows added, disabled with phase badges (7, 9) |

### Functional requirements
| Req | State | Gap / plan |
|---|---|---|
| FR-01 Subjects | ✅ CRUD, archive, reassign-on-delete, search, tabs | 📅 v2 adds "optionally link an online course to a subject" (Phase 9). When `Course` and `LearningDeck` gain `subjectId`, `SubjectRepository.deletionImpact/delete` must include them (Phase 7/9 task) |
| FR-02 Notes editor | 📅 Phase 2 | Design the PencilKit canvas as a **shared component** (`InkCanvas`) from the start: reused by vocabulary ink notes (FR-07), Kanji practice cells (FR-08) and PDF overlays (FR-03) |
| FR-03 Library/PDF | 📅 Phase 3 | Import pipeline must expose content-hash dedup + `sourceProvider/externalFileId` so Classroom materials (FR-10) can reuse it without duplicates; PDF text selection → "Look up" hook for FR-07 |
| FR-04 Tasks | 📅 Phase 4 (model ✅) | `StudyTask` already keeps the **local planned due** (`dueAt`/`dueLocalDate`) and has no provider fields — provider deadline will live on `Assignment` (FR-10) linked by `AssignmentTaskLink`. Kanban must accept a read-only provider badge. Notification service needs stable IDs per (task, offset) — FR-10 reuses it |
| FR-05 Calendar | 📅 Phase 5 | Calendar renders Task due dates from `StudyTask`, so Classroom assignments appear once (as Tasks), never as extra events |
| FR-06 Settings/backup | 📅 Phase 6 | Backup manifest must be extensible (per-module sections) for learning data in Phase 10; OAuth tokens and re-downloadable licensed datasets excluded |
| FR-07 Japanese vocabulary | ❌ none | 📅 Phase 7. Mazii is **link-out only** (no public API verified) |
| FR-08 Kanji Studio | ❌ none | 📅 Phase 8. KanjiVG dataset (CC BY-SA 3.0) built offline, checksummed, attributed |
| FR-09 Review/SRS | ❌ none | 📅 Phase 7 (scheduler, decks, review UI); writing recall in Phase 8 |
| FR-10 Online Courses/Classroom | ❌ none | 📅 Phase 9. ⚠️ Needs owner's Google Cloud project, iOS OAuth client ID bound to the final bundle ID, and a real student test account |

### Data model (§4)
| Entities | State | Plan |
|---|---|---|
| Subject, Notebook, NotePage, Document (`LibraryDocument`), Task (`StudyTask`), ChecklistItem, LocalEvent | ✅ `SchemaV1` | Frozen. Never edited in place |
| PDFInkPage | ❌ | SchemaV2 in Phase 3 |
| EntityLink | ❌ | Added in the first phase that needs it (Phase 3 linking docs↔notes, else Phase 5) |
| ExternalEventCache, IntegrationAccount | ❌ | Phase 5 (cache only if needed) / Phase 9 |
| LearningProfile, LearningDeck, VocabularyEntry, DeckItem, ReviewCard, ReviewEvent, StudySession, KanjiNote | ❌ | Phase 7 |
| KanjiReference (read-only dataset, not SwiftData), PracticeAttempt | ❌ | Phase 8; dataset is a bundled versioned file, attempts in SwiftData + drawing files |
| Course, CourseTopic, CourseLesson, Assignment, SubmissionSnapshot, CourseMaterial, AssignmentTaskLink, SyncCheckpoint | ❌ | Phase 9 |

Migration rule (spec v2 §4 "preserve existing version 1 data"): each phase that adds entities adds `SchemaVn` + a `MigrationStage` in `StudyBloomMigrationPlan`, plus a migration test that writes a store with the previous schema, reopens it with the full plan, and checks that every pre-existing record survives. Additive changes use lightweight stages; anything else needs a custom stage with a dry-run test. No phase may delete or recreate a store to make a migration pass.

### Architecture (§5)
| Item | State | Plan |
|---|---|---|
| Feature folders `JapaneseLearning`, `KanjiStudio`, `Review`, `OnlineCourses` | ❌ | Created when their phase starts (git does not track empty folders) |
| Protocols `DictionaryProvider`, `KanjiDatasetRepository`, `ReviewScheduler`, `ClassroomProvider`, `CourseRepository`, `SyncCoordinator` | ❌ | Introduced in Phases 7–9 with test doubles **only** in test targets |
| Pure domain rules in `Core/Domain` with unit tests | ✅ pattern established | Learning rules (Unicode/kana normalization, SRS, progress definitions, Classroom date mapping, upsert/merge) follow the same pattern |
| AVSpeechSynthesizer TTS, Google Sign-In/URLSession | ❌ | Phase 7 / Phase 9 (see D-22 on SDK vs native PKCE) |

### Tests (§7)
| Area | State |
|---|---|
| v1 unit/persistence/UI tests | Written (44 unit incl. 3 new navigation tests, 3 UI); **not yet run** |
| Learning tests (Unicode/dup senses, dataset checksum/path order, practice coordinates, SRS fake clock/idempotency, OAuth/pagination, sync upsert/partial failure/revoke, UTC deadlines, local vs remote completion, progress denominators, v1→vN migration) | 📅 Phases 7–10; listed in `TEST_REPORT.md` |

## Phase 1 — delivered (v1 scope + v2 deltas)
- **Project**: `StudyBloom.xcodeproj` (Xcode 16 synchronized folders, iPad-only, iPadOS 18), shared scheme with unit + UI tests; `project.yml` XcodeGen fallback.
- **Navigation (v2)**: sidebar with 8 sections, ⌘1…⌘8, per-section `NavigationStack`; Library/Calendar/Tasks/Japanese/Courses show what they will do and in which phase.
- **Design system**: 5 themes, light/dark, semantic roles, WCAG AA enforced by tests; card/section/empty-state/button/phase-badge components.
- **Data**: `SchemaV1` + migration plan; storage folders with file protection; startup error screen that never deletes data.
- **Subjects**: create/edit/validate, duplicate guard, archive/restore, delete with impact + reassignment, search/filter, detail tabs on real queries.
- **Home**: greeting/date in user time zone, quick actions, Today, Due soon, Recent, Subjects — real queries + empty states.
- **Settings (v2)**: theme, time zone, Monday week, handedness, language, storage, privacy; disabled rows for pen/paper (2), calendars (5), backup (6), Japanese goals and review reminder (7), Google Classroom (9).
- **Localization**: 137 strings, Vietnamese source + English.

## Next phases — outline
**Phase 2 Notes** (unchanged from v1 plan): paper templates as a separate layer; `DrawingStore` with atomic staged writes and corrupted-file quarantine; `NotebookRepository`; coordinator-owned `PKCanvasView` packaged as reusable `InkCanvas` (+ `InkToolState` persisted); toolbar incl. `UIPencilInteraction`, stylus-only, handedness; 500 ms autosave; thumbnails; PDF export.

**Phase 7 Japanese vocabulary** (preview, refined when approved): `SchemaV(n)` with learning entities; `JapaneseText` normalizer (NFC, width folding, whitespace, hiragana/katakana folding for search keys only, original surface form kept); `MaziiLink` builder — opens `https://mazii.net/` (query deep link only after validating the format on device) + copy query; vocabulary CRUD/search/dedup suggestion (normalized spelling+reading, distinct senses allowed); CSV import/export with column mapping, preview and row errors; ink notes via `InkCanvas`; decks; `ReviewScheduler` (rule in D-25); review session with idempotent event IDs; progress widgets with explicit definitions; opt-in daily reminder (single notification/aggregated item, never one task per word); Japanese TTS with voice-availability check.

**Phase 8 Kanji Studio**: reproducible dataset build script (outside the app) → KanjiVG Japanese-variant paths validated, normalized, ordered, with version/checksum/licence manifest and attribution screen; allowlisted path parser (no arbitrary SVG); Watch/Trace/Copy/Memory modes on genkouyoushi grids using `InkCanvas`; attempts saved per character/mode; worksheet PDF export; missing data → honest unavailable state.

**Phase 9 Online Courses**: manual courses/lessons first (usable without Google); then Classroom read-only OAuth with PKCE, scopes `classroom.courses.readonly`, `classroom.coursework.me.readonly`, `classroom.courseworkmaterials.readonly`, optional `classroom.topics.readonly` (all prefixed `https://www.googleapis.com/auth/`); `ClassroomProvider` over official v1 REST with pagination, cancellation, Retry-After backoff; upsert by account+course+courseWork (+submission) keys; removals only after a confirmed complete sync; one Task per assignment via `AssignmentTaskLink` (unique both sides), provider deadline stored on `Assignment`, Kanban status never overwritten; Classroom state badge separate from local Done; reminders 24 h/2 h with stable IDs; materials as metadata/links, explicit import into Library through the Phase 3 dedup path.

## Risk log

| # | Risk | Impact | Mitigation |
|---|---|---|---|
| R1 | No macOS/Xcode in the authoring environment; Phase 1 never compiled | Build errors on first open; all later phases blocked by gate | Conservative APIs, Swift 5 mode, XcodeGen fallback, exact commands in `TEST_REPORT.md`. **Owner action: build on a Mac or attach a Mac to the session** |
| R2 | Hand-written `project.pbxproj` needs Xcode 16+ | Project won't load | `project.yml` regenerates it |
| R3 | SwiftData schema evolution across 11 phases | Data loss | Frozen versions, staged migrations, migration tests per phase, never delete store |
| R4 | PencilKit redraw resets / gesture conflicts | Lost ink | Coordinator-owned canvas, shared `InkCanvas`, real-device tests |
| R5 | PDF coordinate/rotation bugs | Misaligned ink | Canonical geometry, rotated fixtures, external re-open |
| R6 | EventKit identifier churn | Duplicate meetings | Identity = calendar + event id + occurrence start; interval refresh |
| R7 | Free Personal Team signing expires in 7 days | App won't launch | Documented; reinstall keeps data |
| R8 | Project lives in the unrelated `personal-finance` repo | Would be published by Pages if merged | Self-contained folder; move to own repo (D-01) |
| R9 | **Mazii has no verified public API** | Users may expect in-app results | Link-out + copy query + user-entered entries; no scraping; direct provider only after official access (spec P1) |
| R10 | **Mazii query deep-link format unverified** | Link opens wrong page | Default to `https://mazii.net/`; enable query links only after on-device validation |
| R11 | **KanjiVG CC BY-SA 3.0 share-alike** | Licence non-compliance | Ship derived dataset under CC BY-SA with attribution to Ulrich Apel; manifest with version/checksum; app code licence unaffected; owner confirms distribution intent |
| R12 | KANJIDIC2/JMdict licence terms | Non-compliance | Only after verifying current EDRDG licence; otherwise manual Vietnamese notes |
| R13 | **Google OAuth: consent screen verification, test-user limits, school Workspace admin may block third-party apps** | Classroom sync unusable | Manual courses remain fully usable; actionable error states; integration marked unverified until a real student account passes |
| R14 | OAuth client tied to bundle ID | Rework if bundle ID changes | Owner finalizes bundle ID (D-17) before creating the iOS OAuth client |
| R15 | Classroom data sensitivity (grades, student info) | Privacy | Never log tokens/grades; minimal caching; explicit cache removal; Keychain for credentials |
| R16 | Duplicate tasks/materials on re-sync | Cluttered Kanban | Stable provider keys, unique `AssignmentTaskLink`, upsert tests with two syncs and multi-page responses |
| R17 | Overwriting personal task state from Classroom | Lost user intent | Provider fields vs local fields separated; remote changes only *suggest* status changes |
| R18 | Notification limits (iOS keeps ~64 pending) with many assignments + reviews | Missed reminders | App-managed queue scheduling the nearest N; one aggregated review reminder per day |
| R19 | SRS definitions ("words learned", streak) ambiguous | Misleading progress | Exact definitions recorded (D-25) and unit-tested with a fixed clock |
| R20 | Scope growth (11 phases) on an unverified foundation | Compounding errors | Strict gates; no module code before its phase |
