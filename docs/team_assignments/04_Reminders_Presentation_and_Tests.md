# Assignment 4 — Reminders presentation and tests

> Development base: branch from the shared develop branch. The unfinished Reminders draft is preserved locally by the lead and is not part of the shared implementation.

Prepared: 9 December 2026. Owner: teammate 4 (name to assign). Difficulty: beginner for presentation; lead owns service/navigation work.

## Project and honest starting status

DamPka | ដាំផ្កា is Flutter Web inside Telegram, hosted on Netlify, with a Supabase backend. Keep the existing Library / My Garden / Reminders / Info navigation. English default, Khmer alternative. In-app reminders appear when the app opens/refreshes; do not add push notifications, background jobs or a new reminder server.

Library, garden setup, My Garden and tracker have local mock implementations. Reminders draft files exist but are NOT a finished, tested milestone. In particular, the draft view references an `onReminders` tracker callback that is not yet present, localization entries are incomplete, and the shared preview does not yet wire the Reminders tab. Do not advertise these screens as working or start from the current unverified tree.

The clean `develop` checkpoint excludes these draft files and their assets; they are preserved on local `wip/reminders-draft`. The lead must supply agreed reminder state fixtures and callback signatures before your coding begins. Inspect that branch separately; do not merge its incomplete implementation wholesale. Your assignment does not include fixing all those integration problems.

## Design reference

- [Due-task Reminders frame](https://www.figma.com/design/VtU3RD6SKTmyco65z8MaSw?node-id=49-38)
- [No tasks due now frame](https://www.figma.com/design/VtU3RD6SKTmyco65z8MaSw?node-id=49-110)

These were inspected earlier; recheck the actual frames before implementing changes. Reuse the supplied icons in `assets/reminders_ui/` and the existing green/white shared styles. Preserve provenance files. A frame's existence does not prove its prototype connections are implemented.

## First small deliverable

With the lead's fixtures, render and test two display cases:

1. At least one task due today, with overdue/today/upcoming counts.
2. Nothing due now, but one upcoming task still visible.

Start with one widget test or one presentation fix. Subsequent reviewed issues can add empty/error/loading layout checks. Do not implement another scheduling algorithm.

## Files and ownership

Your primary file: `lib/screens/reminders/reminders_screen.dart`.

Your proposed new test file: `test/reminders_screen_test.dart` (not currently present; agree fixture inputs with the lead).

Draft dependencies on `wip/reminders-draft` (not available on the clean baseline until the lead supplies reviewed interfaces):

- `lib/data/models/reminders_state.dart`
- `lib/data/models/my_garden_state.dart`
- `lib/data/models/care_tracker_data.dart`
- `lib/data/services/reminders_service.dart`
- `lib/screens/reminders/reminders_view.dart`

The lead owns those models/services, privacy boundaries, shared source concurrency, lifecycle/navigation and `tool/library_preview.dart` wiring. Coordinate shared widget edits and request localized strings from person 5. No database, Supabase, Storage or dependency changes.

## Data and callbacks

Display the supplied `RemindersState`; a `ReminderTask` identifies a garden entry, personal task and due date. Card identity must include entry ID AND task ID. Two entries of the same catalogue plant must remain independent.

The lead supplies callbacks for Record, Care tracker, Library, My Garden, Info, Retry/Refresh and Sign in. Your buttons invoke them with the correct row. Do not mark a task complete on tap; the existing record form requires explicit observation/action and a confirmed save. Do not send HTTP from the widget.

Rules:

- Separate Overdue, Due today and Upcoming. Use supplied date/group calculations.
- No tasks due now does not mean no upcoming tasks.
- Off intervals, stopped entries and deleted tasks must not appear as scheduled tasks.
- Recording watering must not complete a soil check. Completing one custom task must not clear other tasks.
- Loading/error/expired/forbidden are not a successful empty result. Private rows must disappear when access is lost; the lead tests that boundary.
- Reminders use personal intervals, not invented watering/fertilizer recommendations. Preview sample labels must remain honest.

## Testing and handoff

After the lead supplies the ready baseline:

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter test test/reminders_screen_test.dart
flutter analyze
flutter run -d chrome -t tool/library_preview.dart
```

The new test command applies after you create the agreed test file. Reminders is not currently reachable through that preview; the lead must first wire it. Do not report a failed route as a production backend problem.

Widget acceptance: counts match fixtures; upcoming survives the no-due state; Record and Care tracker trigger distinct callbacks with correct entry/task IDs; tab callbacks work; all actions fit at 320px/390px widths and large text. Check English/Khmer and scrolling. Do not invent successful test results.

Branch `feature/reminders-presentation` from the agreed `develop` checkpoint. PR into `develop`, with fixtures, screenshots if relevant, actual test outcomes and remaining service dependencies. No push to production `master`. The lead performs end-to-end mock checks that recording care updates tracker, My Garden and Reminders consistently, then later verifies the real backend separately.

Keep your report section about presentation, grouping and tests you actually implemented. See [lead assignment](01_LEAD_Backend_and_Integration.md).
