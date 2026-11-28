# StudyBloom

A personal, offline-first study workspace for iPad: handwritten notebooks, PDF library, calendar, Kanban tasks, Japanese learning (vocabulary, Kanji stroke practice, spaced repetition) and online courses (manual + read-only Google Classroom). Native Swift/SwiftUI with SwiftData, PencilKit, PDFKit and EventKit. No account, no server, no analytics. UI language: Vietnamese (default) and English.

> **Status: Phase 1 of 11 (Foundation), updated to spec v2.** Works today: navigation (8 sections), themes, Subjects (create/edit/archive/delete/search), the Home dashboard from real local data, and Settings. Notes (Phase 2), Library/PDF (3), Tasks (4), Calendar (5), Backup (6), Japanese vocabulary & review (7), Kanji Studio (8) and Online Courses / Google Classroom (9) are not built yet; the app labels each with its phase.
>
> **The Phase 1 source has not been compiled yet**: it was written without access to a Mac. See `TEST_REPORT.md`.

## Requirements
- A Mac with **Xcode 16 or newer** (the project uses Xcode 16's synchronized-folder format). Record your exact macOS/Xcode/SDK versions in `TEST_REPORT.md` after the first build.
- iPadOS 18+ simulator or device. Target device: iPad Air M4.
- No third-party dependencies.

## Build & run
```bash
cd StudyBloom
open StudyBloom.xcodeproj
```
Command line:
```bash
xcodebuild -list -project StudyBloom.xcodeproj
```
```bash
xcodebuild -project StudyBloom.xcodeproj -scheme StudyBloom -destination 'platform=iOS Simulator,name=iPad Air 11-inch (M3)' build test
```
Use any iPad simulator listed by `xcrun simctl list devices available`.

If Xcode refuses to open the project, regenerate it (XcodeGen is only a build tool):
```bash
brew install xcodegen
```
```bash
xcodegen generate
```

## Installing on your own iPad (signing)
1. Xcode ▸ Settings ▸ Accounts: add your Apple ID.
2. Select the **StudyBloom** target ▸ Signing & Capabilities: choose your team, and change the bundle identifier `dev.studybloom.StudyBloom` to something unique (e.g. `com.<yourname>.studybloom`).
3. Connect the iPad by cable, enable **Developer Mode** on the iPad (Settings ▸ Privacy & Security), select it as the run destination and press Run.

**Free Apple ID (Personal Team):** the provisioning profile expires after **7 days**; the app then refuses to launch until you build and run it again from Xcode. Re-installing over the existing app keeps your data; *deleting* the app deletes its data. **Paid Apple Developer Program:** one-year profiles, and distribution via TestFlight/App Store. There is no permanent free sideloading route.

## Where your data lives
`Application Support/StudyBloom/` inside the app container:
- `StudyBloom.store` — SwiftData metadata (subjects, notebooks, tasks, events, documents)
- `documents/`, `notebooks/`, `annotations/`, `thumbnails/` — binary files (used from Phase 2)

Everything is local. Nothing is uploaded. Backup/restore to a file (Files, iCloud Drive, Google Drive via Files) arrives in Phase 6 — until then, **don't delete the app** if you want to keep your data.

## Settings
- **Theme:** Strawberry Milk (default), Matcha, Lavender, Blueberry, Peach; follows light/dark mode.
- **Language:** the app follows the iPad's per-app language: Settings ▸ Apps ▸ StudyBloom ▸ Language (path may vary by iPadOS version). The in-app button opens that page.
- **Time zone:** default Asia/Ho_Chi_Minh; weeks start on Monday.
- **Handedness:** stored now; used by the editor toolbar in Phase 2.

## Coming in later phases (setup notes for then)
- **Google Drive files (Phase 3):** install Google Drive, then in the Files app ▸ ⋯ ▸ Edit, enable Google Drive. StudyBloom imports a *copy* of the files you pick.
- **Outlook / Google Calendar (Phase 5):** add the accounts in iPad Settings ▸ Calendar ▸ Calendar Accounts (path may vary), then choose calendars inside StudyBloom. StudyBloom reads them (read-only) via EventKit and asks for calendar access only at that point. Company policies may block calendar sync.
- **Reminders (Phase 4):** notification permission is requested only when you enable a reminder.
- **Mazii (Phase 7):** StudyBloom opens mazii.net in the browser for lookups and lets you save words you enter yourself. Mazii has no verified public API, so there are no automatic in-app dictionary results.
- **Kanji stroke order (Phase 8):** uses KanjiVG data (© Ulrich Apel, CC BY-SA 3.0), bundled offline with attribution.
- **Google Classroom (Phase 9), owner setup required:** create a Google Cloud project, enable the Classroom API, configure the OAuth consent screen (add yourself as a test user while unverified) and create an **iOS OAuth client** for the app's final bundle ID. Access is read-only; StudyBloom never submits work. Your school's Google Workspace admin may block third-party apps — manual courses keep working regardless.

## Project layout
```
StudyBloom/
  App/                    entry point, bootstrap, root navigation
  Core/DesignSystem/      theme tokens, colours, components
  Core/Domain/            pure rules (dates, due dates, ordering, validation)
  Core/Files/             storage folders, safe relative paths
  Core/Models/            SwiftData SchemaV1 + migration plan
  Core/Persistence/       container factory, repositories
  Core/Services/          settings store
  Features/{Home,Subjects,Settings,Shared}/   (JapaneseLearning, KanjiStudio, Review, OnlineCourses… added in their phases)
  Resources/              assets, Localizable.xcstrings
StudyBloomTests/          unit + persistence tests
StudyBloomUITests/        UI tests (in-memory store)
```

## Known limitations (Phase 1)
- Not yet compiled or run (see `TEST_REPORT.md`).
- No handwriting, PDF, tasks UI, calendar, backup, Japanese learning or online courses yet.
- Language switching is via iPad Settings only.
- App icon is a simple generated placeholder.

Docs: `IMPLEMENTATION_PLAN.md` (roadmap & risks), `DECISIONS.md`, `TEST_REPORT.md`, `CLAUDE.md` (guidance for AI-assisted development).
