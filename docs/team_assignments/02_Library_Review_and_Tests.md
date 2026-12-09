# Assignment 2 — Library presentation and behavior review

> Development base: branch from the shared develop branch. The unfinished Reminders draft is preserved locally by the lead and is not part of the shared implementation.

Prepared: 9 December 2026. Owner: teammate 2 (name to assign). Difficulty: beginner, with lead support.

## Project information

DamPka | ដាំផ្កា is a Flutter Web Telegram Mini App for beginner gardeners. Backend: Supabase PostgreSQL/Edge Functions; hosting: Netlify. Main tabs: Library, My Garden, Reminders, Info. English is default and Khmer optional. Keep Flutter code portable to Android. Do not add a new framework or dependency for this assignment.

Telegram authentication/logout already exist. The local Library, search, filters and plant details are built with mock data. Your job is to review and improve that foundation, not rebuild it. Real catalogue API implementation belongs to the lead. Reminders is unfinished in the current working tree; wait for the lead's tested development checkpoint before cloning your task branch.

Design reference: [final Figma screens](https://www.figma.com/design/VtU3RD6SKTmyco65z8MaSw?node-id=208-513). Follow the existing green/white visual language; inspect actual frames before changing layout. Ask for a matching frame if the intended behavior is unclear.

## Your first small task

Verify search/filter/reset behavior and add one meaningful missing regression test or fix one reproducible defect. Open a PR for that small change before taking more work. If all behavior is already covered and correct, report it; agree on another real gap rather than making cosmetic changes to claim work.

1. Start the local mock preview and click `Reply: design examples`.
2. Search for Mint, clear the query, combine filters and clear them.
3. Verify all five category choices come from the existing model, not the older three-category design.
4. Try a search with no matching examples. Distinguish no matches from unavailable catalogue/error.
5. Open a result and confirm the selected plant's identity is retained in details and Add to Garden.
6. Record a reproducible issue, improve it within your ownership, and test the correction.

## Files you may work in

- `lib/screens/library/library_results_screen.dart`
- `lib/screens/library/library_search_screen.dart`
- `lib/screens/library/library_filters_screen.dart`
- `lib/screens/library/library_status_screen.dart`
- `lib/screens/library/plant_details_screen.dart`
- `lib/screens/library/plant_credits_screen.dart`
- `test/library_results_flow_test.dart`, `test/library_status_screen_test.dart`, `test/plant_details_screen_test.dart`

Do not modify garden setup files even though they share the Library folder. Coordinate edits to `library_widgets.dart`; it is shared by other features. Request localization keys from person 5. Do not edit `lib/main.dart`, the preview harness, API/services/models, database, Netlify settings or catalogue records yourself.

## Data connection and content rules

The lead supplies `PlantLibraryService` state and the selected `PlantSummary`/details data. Your widgets display that data and call the supplied callbacks; they do not fetch Supabase directly. The local `PlantLibraryApi` represents an approved proposed contract, not a confirmed live endpoint.

Read `lib/data/models/plant_summary.dart`, `plant_library_state.dart` and `plant_details_preview_data.dart` before changing widgets. Field additions require lead agreement. Mock illustrations are not licensed catalogue photos and must not silently become production catalogue imagery.

The last recorded catalogue inspection found no published plants or approved photos. This is historical, not a new database audit. Never publish data or remove publication checks to populate the UI. Keep missing research/advice marked pending or unavailable. Do not invent facts, credits, source links, category IDs or scientific names. Publication and image-rights filtering must ultimately be enforced by the backend.

## How to run and test

From the tested checkout, with the team's pinned Flutter SDK:

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter run -d chrome -t tool/library_preview.dart
```

The toolbar is development-only. It does not appear in the deployed app. If the shared baseline is not ready, ask the lead rather than fixing unrelated draft Reminders errors.

Targeted checks:

```sh
flutter test test/library_results_flow_test.dart test/library_status_screen_test.dart test/plant_details_screen_test.dart
flutter analyze
```

Manually check English/Khmer, 390px and 320px widths, large text and scrolling. Expected: correct selected plant, working resets, honest empty/error messages, no clipped actions. An automatic test should reproduce a real edge case rather than merely repeat widget implementation.

## Branch, handoff and done

After the lead announces the baseline:

```sh
git switch develop
git pull --ff-only origin develop
git switch -c feature/library-review
```

Use your own Git account, commit only your task files and open a PR into `develop`. Do not push to `master`: it triggers production deployment. Never include secrets, dumps or real user data.

PR contents: problem, before/after behavior, exact tests and outcomes, manual steps, screenshots if layout changed, and remaining limitations. Include a short report paragraph explaining what you personally implemented. The lead runs full tests and both normal/preview builds before integration. No task is done solely because a screenshot looks right.

See [lead integration rules](01_LEAD_Backend_and_Integration.md) for shared-file ownership and backend dependencies.
