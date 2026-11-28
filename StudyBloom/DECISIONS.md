# Decisions

Each entry: the choice, why, and how to reverse it. Ambiguities are resolved with the smallest reversible option (spec §0).

### D-01 Project location
The only repository available to the authoring session is `personal-finance` (an unrelated web app). StudyBloom lives in a self-contained `StudyBloom/` folder on branch `claude/pensive-ramanujan-uy6qk3`, touching no finance-app files. **Do not merge this branch into `main` of that repo** — GitHub Pages would publish the folder. Reverse/recommended: create a dedicated `studybloom` repo and move the folder (`git subtree split --prefix StudyBloom` keeps history).

### D-02 Hand-written Xcode project + XcodeGen fallback
No Mac was available, so `StudyBloom.xcodeproj` is written by hand using Xcode 16 "synchronized folders" (`PBXFileSystemSynchronizedRootGroup`), which means new files on disk are picked up without editing the project. Requires Xcode 16+. If it fails to open, `xcodegen generate` with `project.yml` recreates it.

### D-03 iPad-only, iPadOS 18 deployment target
`TARGETED_DEVICE_FAMILY = 2`, `IPHONEOS_DEPLOYMENT_TARGET = 18.0` as proposed in the spec. Uses `@Entry`, `@Observable`, SwiftData. Lowering to 17 would require replacing `@Entry` with manual `EnvironmentKey`s.

### D-04 Swift 5 language mode
Code is written to be concurrency-safe (UI and repositories `@MainActor`, background work in detached tasks with value inputs) but compiled in Swift 5 mode so the first build is not blocked by strict-concurrency diagnostics that could not be checked here. Switch to Swift 6 after the first successful build.

### D-05 UUID references instead of SwiftData relationships
Records reference each other by UUID (`subjectId`, `notebookId`, `taskId`) matching the logical model in spec §4. Benefits: no accidental cascade deletes, archive JSON maps 1:1, migrations simpler. Cost: the repository layer must enforce integrity (it does for subject deletion; orphan checks will be added per feature).

### D-06 Model naming
`Task` → `StudyTask` (avoids shadowing Swift Concurrency `Task`); `Document` → `LibraryDocument` (avoids SwiftUI/UIKit clashes); `Subject.description` → `summary` (avoids `CustomStringConvertible`); `Document.mimeType` → `contentType` (stores a UTI, which is what the system APIs use).

### D-07 Schema V1 contains future-phase entities
`Notebook`, `NotePage`, `LibraryDocument`, `StudyTask`, `ChecklistItem`, `LocalEvent` are defined now so Home and Subject tabs query real (empty) data, and so later phases start without a migration. Not yet in V1: `PDFInkPage`, `EntityLink`, `ExternalEventCache`, `IntegrationAccount` — added in V2+ via a lightweight migration stage when their phase begins.

### D-08 Date-only values stored as `yyyy-MM-dd` strings
Date-only due dates and all-day event dates are stored as `LocalDate` ISO strings, not `Date`, so the day never shifts when the time zone changes. Timed values are absolute `Date` instants. Overdue for date-only = after the local day ends in the user's time zone.

### D-09 Settings in UserDefaults, not SwiftData
Theme, time zone, handedness are small per-device preferences in `UserDefaults` via `SettingsStore` (`@Observable`). Phase 6 backup will export them as a JSON section. Calendar selections (Phase 5) may move into SwiftData if they need relationships.

### D-10 Language selection uses iPadOS per-app language
SwiftUI `Text` and `String(localized:)` resolve strings from the bundle's preferred localization, so an in-app switch would require relaunch tricks. Phase 1 shows the current language and opens the app's page in iPad Settings, where iPadOS offers a per-app language picker (available because the app ships `vi` and `en`). Reversible: an in-app override can be added later.

### D-11 Gregorian calendar, Monday first, default Asia/Ho_Chi_Minh
Regardless of device region, the app calendar is Gregorian with `firstWeekday = 2` and ISO week rules. The time zone defaults to `Asia/Ho_Chi_Minh` and can be changed in Settings; invalid stored values fall back to the default.

### D-12 Subject names are unique among active subjects (case-insensitive, diacritics significant)
"Toán" and "TOÁN" conflict; "Toán" and "Toan" do not (different Vietnamese words). Archived subjects don't block reuse; restoring one whose name is now taken shows an error instead of creating a duplicate. Reversible by removing `ensureUniqueName`.

### D-13 Subject delete = reassign, never cascade
Archive is the default action. Permanent delete shows counts of linked notebooks/documents/tasks/events and reassigns them to another subject or to "no subject" in a single save (rolled back on failure).

### D-14 Unimplemented features are shown, disabled, with a phase badge
Library, Calendar and Tasks sections and quick actions like "New Note" exist in navigation but clearly say which phase delivers them. Nothing pretends to work (spec §7 "no placeholder UI claiming functionality").

### D-15 Colour roles
Pastels are fills only; text on pastel uses dark `onAccent` ink (#332D3A). Tinted text/icons use a darker `accentStrong` per theme (e.g. #A3475F for Strawberry Milk) because the spec accent #E8A9B8 is only 2.0:1 on white. Dark mode uses neutral dark surfaces and the light accent as `accentStrong`. All pairs ≥ 4.5:1, enforced by `ThemeContrastTests`.

### D-16 Tests run against isolated stores
Unit tests use in-memory containers or temporary directories; the hosted app itself switches to an in-memory store when `XCTestConfigurationFilePath` is set or `-ui-testing` is passed, so tests never touch real user data.

### D-17 Placeholder bundle identifier
`dev.studybloom.StudyBloom` is a placeholder. The owner must change it to something unique to their Apple ID team before signing (README).

## Spec v2.0 (2026-11-28)

### D-18 Adopting spec v2 without rebuilding
v2 supersedes v1. Existing Phase 1 code is preserved; only v2 deltas that belong to Phase 1 were applied (8-section navigation, Settings rows, privacy wording, strings, tests). Phase 1's gate is still unverified, so no Phase 2–11 code was written (spec §0: build and test each slice before the next).

### D-19 Schema roadmap
`SchemaV1` stays frozen even though it has never shipped, because the owner may already have built and used it. New entities arrive in the phase that needs them as `SchemaV2…n` with a `MigrationStage` and a migration test (previous-schema store → full plan → records intact). Learning/course records reference subjects/tasks by UUID like V1 (D-05), and their provider identity uniqueness (account + course namespace) is enforced in repositories and with `@Attribute(.unique)` on composite string keys.

### D-20 Mazii is link-out only
No public, documented Mazii API was confirmed (spec §3 FR-07, §9). StudyBloom will open `https://mazii.net/` in the system browser and offer "copy query"; a query deep link is used only after its format is validated on a real device. No scraping, no private endpoints, no stored Mazii content beyond what the user types. A `MaziiDictionaryProvider` exists only after the owner supplies official API access, terms and a response contract (P1).

### D-21 KanjiVG dataset pipeline
Stroke data comes from KanjiVG (CC BY-SA 3.0, Ulrich Apel). A reproducible build script (run on a developer machine, not in the app) selects the Japanese variant, validates and orders paths with an allowlisted path-command parser, normalizes coordinates, and writes a versioned data file plus a manifest (source version, checksum, licence, attribution). The derived data file is distributed under CC BY-SA 3.0; the app shows the attribution. Missing characters show an "unavailable" state — strokes are never guessed.

### D-22 Classroom authentication (open, decide at Phase 9)
Options allowed by the spec: Google Sign-In for iOS SDK, or native `ASWebAuthenticationSession` + PKCE via URLSession. Tentative choice: native PKCE (no third-party dependency, read-only incremental scopes, tokens in Keychain). Revisit if Google's iOS client requirements make the SDK necessary. Either way: no client secret in the app; owner creates the Google Cloud project, enables the Classroom API, configures consent and an iOS OAuth client for the final bundle ID.

### D-23 Assignments reuse Tasks; personal vs remote completion are separate
Each imported assignment gets at most one `StudyTask`, linked by `AssignmentTaskLink` (unique on both sides). The provider deadline and Classroom submission state live on `Assignment`/`SubmissionSnapshot`; `StudyTask.dueAt/dueLocalDate` remain the user's planned due date (no change to `StudyTask` needed). Remote changes update the provider badge and may *suggest* a Kanban change but never overwrite it. Local Done ≠ submitted. Calendar and Home show the Task, never a second event.

### D-24 Subject deletion must cover learning/course records
When `Course.subjectId` and `LearningDeck.subjectId` arrive (Phases 7/9), `SubjectRepository.deletionImpact` and `delete(reassigningTo:)` must count and reassign them too, with tests. Tracked in `IMPLEMENTATION_PLAN.md`.

### D-25 Spaced-repetition rule (provisional, finalized and tested in Phase 7)
Intervals by stage: [1, 3, 7, 14, 30] days, stage index 0…4 (cap 4). Ratings: **Again** → stage 0, card re-queued in the current session and due again next local day; **Hard** → stage unchanged, interval = max(1, half of the stage interval); **Good** → stage + 1; **Easy** → stage + 2 (both capped). Next due = start of the local day (user time zone) that is *interval* days after the review day, so a card is due for that whole day. State is per card and direction. Each review event carries a client-generated UUID; a repeated ID is ignored (rapid double taps). "Word learned" = at least two Good/Easy reviews on different local days. "Streak" = consecutive local days with at least one completed study activity. New-card limit is separate from due reviews. None of this is presented as JLPT proficiency.
