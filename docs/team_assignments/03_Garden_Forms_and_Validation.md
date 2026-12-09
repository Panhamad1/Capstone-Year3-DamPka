# Assignment 3 — Garden forms and validation review

> Development base: branch from the shared develop branch. The unfinished Reminders draft is preserved locally by the lead and is not part of the shared implementation.

Prepared: 9 December 2026. Owner: teammate 3 (name to assign). Difficulty: beginner, with small PRs.

## Project information and existing work

DamPka | ដាំផ្កា uses Flutter/Dart for a Telegram Mini App, Supabase for backend data, and Netlify hosting. Tabs are Library, My Garden, Reminders and Info. English is default, Khmer alternative; retain Android portability. No AI scanner or push notifications in this scope.

Add to My Garden, My Garden home and the care tracker already exist locally with temporary in-memory data. Keep them. Your task is a focused forms/validation contribution; the lead owns backend persistence, ownership/security, service logic and integration. Reminders has unfinished code, so first wait for the lead's tested checkpoint.

Design: [Figma final screens](https://www.figma.com/design/VtU3RD6SKTmyco65z8MaSw?node-id=208-513). Inspect the relevant setup frames before changing UI. Do not invent extra setup steps.

## First task: one validation improvement

1. Add a mock plant with nickname, date, observed growth stage, growing conditions and a user-chosen check interval.
2. Try an empty optional nickname, an overly long nickname, zero/negative/decimal interval input and cancelling edits.
3. Inspect existing tests and identify one actual missing edge case or confusing error message.
4. Make the smallest fix/test and submit it before expanding scope.

Do not take responsibility for the full tracker. Later small issues can cover keyboard scrolling, back/cancel preservation or setup accessibility after the first PR is reviewed.

## Ownership

Primary implementation file: `lib/screens/library/garden_setup_flow.dart`.

Primary tests: `test/garden_setup_flow_test.dart`. Read `test/garden_setup_service_test.dart` for current rules; service changes belong to the lead.

Read-only context:

- `lib/data/models/garden_setup_draft.dart`
- `lib/data/services/garden_setup_service.dart`
- `lib/screens/library/garden_preview_screen.dart`
- `lib/screens/garden/my_garden_screen.dart`
- `lib/screens/garden/care_tracker_forms.dart`

Changes to tracker forms or My Garden widgets need a separate agreed issue. Do not edit shared services/models, routing, preview harness, dependencies, authentication, backend or Netlify. Request text keys from person 5 rather than changing generated localization files.

## Rules your form must preserve

- One catalogue plant may have multiple independent garden entries. Keep entry IDs distinct; nicknames and plant IDs are not ownership keys.
- Care templates must be reviewed/active before copying; the current mock starts with an empty personal plan rather than fake approved advice.
- The user chooses a check interval or Off. Conditions and growth-stage changes must not silently recalculate it.
- Only applicable growth stages from the supplied plant details are selectable. Do not invent stages to match a screenshot.
- Checking soil/roots and actually watering are separate actions. A date is not a watering recommendation.
- Fertilizer reminders/advice must not be automatically enabled.
- Save requires confirmation. A timeout/lost response is not success. Retry must reuse the existing operation, not submit a duplicate.
- Current nickname/condition limits are preview validation rules, not proof of database column sizes. The backend will validate independently.

## How this connects

The form creates a `GardenSetupDraft`. `GardenSetupService` prepares an operation and calls `GardenSetupStore`; a successful result is a `GardenSetupReceipt`. The preview currently injects `MockGardenSetupStore`. The lead will supply real owned persistence and confirm contract changes. Your screen should keep using the supplied service/callbacks and never call Supabase directly.

Unsaved edits must not change the garden list. Confirmed saves navigate using the returned entry, not a guessed ID. If a backend rule differs from a preview limit, report it to the lead rather than silently changing one side.

## Local verification

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter run -d chrome -t tool/library_preview.dart
flutter test test/garden_setup_flow_test.dart test/garden_setup_service_test.dart
flutter analyze
```

Preview route: `Reply: design examples` → select plant → Add to My Garden → personal plan → setup → conditions → interval → save.

Use `Garden save: failure`, then `success` and retry. Expected: input retained and one entry after confirmation. Test `lostResponse` too; a retry should not create a second entry. Add the same plant twice normally to confirm intentional separate entries still work. Switch `Garden view: saved` to see created entries.

Test narrow windows and keyboard visibility: users must reach the validation message and Save button. Review English/Khmer layout. Refresh/restart clears mock data; that is not a persistence defect in this preview.

## Branch and completion

Branch `feature/garden-form-validation` from the lead's agreed `develop` checkpoint. Submit small PRs to `develop`, never `master`. Use your own author identity. Include exact reproduction steps, test results and a short explanation of draft, operation and receipt in your own words for the report. Do not claim database persistence, real ownership or phone tests from local mocks.

Done: approved validation behavior works, existing setup flow still passes, no unrelated files changed, and the lead confirms the integrated builds. See [integration rules](01_LEAD_Backend_and_Integration.md).
