# Assignment 1 — Project lead: backend and integration

> Development base: branch from the shared develop branch. The unfinished Reminders draft is preserved locally by the lead and is not part of the shared implementation.

Prepared: 9 December 2026. Owner: project lead (you).

This is a proposed assignment, not permission to deploy or change the live database. No teammate names or deadlines have been assumed.

## Project and current starting point

DamPka | ដាំផ្កា is a Flutter/Dart plant-care Telegram Mini App for Capstone I. Flutter Web is hosted on Netlify. Supabase provides PostgreSQL, Edge Functions and future photo Storage. Keep Android portability. The four tabs are Library, My Garden, Reminders and Info. English is default; Khmer is an alternative.

Authentication/logout have been deployed. The user confirmed real phone sign-in and rejection of an older session after sign-out-everywhere, then successful re-sign-in. Natural live session expiry remains unverified. Library, plant details, Add to Garden, My Garden and the care tracker exist locally with mocks; they are not connected end to end to real persistence. Reminders has draft models/service/screens but incomplete integration and validation. No new test run was performed while preparing these assignments.

The current working tree contains many uncommitted files. The README/handoff contain older status statements. This assignment reflects the inspected local tree and the latest explicit user decisions, not a fresh live Supabase audit. The older blueprint's three categories are superseded by the user's decision to use all five database categories; English is default. The private photo journal is a later approved direction despite an older scope exclusion. Preserve those distinctions in the report.

## What to do with work already built

Keep it as the team's shared foundation. Do not delete screens or ask teammates to rebuild working features to create contribution history. Existing work remains attributed to its actual authors; each teammate contributes real improvements, tests and documentation under their own Git identity.

Before anyone branches:

1. Inventory local changes and distinguish completed mock milestones from unfinished Reminders work.
2. Decide whether to finish the draft Reminders connections or safely isolate them on a separate development branch. Preserve every draft; do not push an incomplete build.
3. Run analysis, tests, the normal web build and the Library preview build. Record actual results. Historical counts are not proof that today's tree passes.
4. Review tracked files, asset provenance and secrets. Stage explicit approved paths, not the whole workspace blindly.
5. Prepare a tested development checkpoint. Share its exact commit with all teammates.

The existing Netlify site automatically builds pushes to `master`. Prepare a non-production integration branch such as `develop` for the local foundation. Before pushing it, check whether Netlify branch builds/previews would publish it; do not assume a development branch is private or deployment-free. Keep production merges separately approved. No branch or setting is changed by this document.

## Your responsibility

Own backend contracts, authorization, database migrations, shared services, application navigation and final integration. Also own the later private-photo backend and offline synchronization design. Those larger items are separate milestones, not hidden requirements for the beginner teammates.

Existing source areas:

- `supabase/functions/telegram-auth/` and `supabase/functions/dampka-api/`.
- `supabase/functions/_shared/`, `supabase/migrations/`, `supabase/tests/`.
- `lib/data/models/`, `lib/data/services/`, `lib/platform/`.
- `lib/main.dart`, `tool/library_preview.dart`, shared navigation and lifecycle handling.
- `supabase/README.md` documents the existing backend contract.

The verified project reference from earlier work is `kugffyrzcegwykinenjs`. Telegram launch data is checked server-side. The issued opaque session token is NOT a Supabase Auth JWT. Private operations must validate that session and ownership through the trusted gateway. A UI access gate is not database authorization.

Existing documented gateway actions are `session.status`, `session.logout`, `session.logout_all`, `gardens.list` and `gardens.get`. The local Library HTTP adapter targets a proposed `plant-library` contract; that is not evidence of a deployed function. Do not invent other deployed actions or database columns.

## Ordered implementation milestones

1. Establish the tested checkpoint and publish agreed developer setup instructions with teammate 6.
2. Recheck the actual schema/permissions and approve exact API contracts before backend coding. Preserve IDs, relationships and populated catalogue rows. Separate public catalogue from private data.
3. Implement public catalogue reads and server-side publication/photo eligibility. An empty published catalogue must remain empty until reviewed publication is separately approved.
4. Implement owned garden creation/read/update and independent copied personal plans, then task/log persistence. Define server validation, stable operation identity, retries and conflict handling; mock operation IDs/revisions alone are not a production protocol.
5. Adapt the existing frontend services without changing their screen-facing behavior silently. Integrate one flow at a time; retain separate mock entrypoints.
6. Integrate Reminders against the same saved task dates, then Info and language switching.
7. Design private-photo access, logout/cache clearing and offline conflict/deletion rules as separately reviewed milestones.

Keep RLS enabled. Do not expose bot tokens or privileged keys. Require session-expiry, revocation and two-user isolation tests for private backend actions. Do not use live user data as teammate fixtures.

## How six people connect their work

| Person | Bounded ownership | Connection you provide |
| --- | --- | --- |
| 2 | Library presentation and behavior review | Catalogue service and plant-selection callback |
| 3 | Garden forms and validation review | Save receipt, owned entry ID and tracker service |
| 4 | Reminders presentation/tests | Shared scheduling service and entry/task callbacks |
| 5 | Info screen and language review | Approved content, locale controller and link callback |
| 6 | Onboarding, regression checks and proposed CI | Tested baseline, safe commands and review |

Agree on model fields, errors and callbacks before implementation. Retain existing interfaces where possible: `PlantLibraryService`, `GardenSetupStore`, `MyGardenSource` and care tracker data. CareTrackerService is currently in-memory; design persistence deliberately rather than pretending it already has an interchangeable network adapter.

Record/check completion must update the same entry in tracker, My Garden and Reminders. Watering is a separate record. Off/stopped reminders stay off; conditions do not calculate intervals; fertilizer advice stays pending unless reviewed. No push notifications or AI scanner.

## Branches, shared files and acceptance

Proposed flow: teammates branch from the agreed `develop` checkpoint, open small PRs into `develop`, receive another person's review, then you merge and run connected regression tests. Only an explicitly approved release goes from `develop` to `master`. If the team chooses another base, update all six guides before work begins.

Reserve `lib/main.dart`, `tool/library_preview.dart`, shared services/models, dependencies, Netlify configuration and backend files for your coordination. Person 5 coordinates ARB edits; teammates request keys instead of all editing generated localization files. Shared widget changes require coordination. Do not solve conflicts by choosing one entire side and losing another teammate's work.

Baseline commands, from repository root:

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter analyze --no-pub
flutter test --no-pub
flutter build web --release --no-pub
flutter build web --release --no-pub -t tool/library_preview.dart
```

Both build commands write `build/web`; rebuild the normal entrypoint before any later approved production packaging. Flutter is pinned in this repository to 3.47.6 / Dart 3.13.5; do not upgrade during task division.

Backend validation also includes synthetic unit tests and controlled integration/isolation checks. Never execute live SQL tests or deploy functions merely because a frontend PR passes. A failed save must not display success or duplicate records on retry.

Done means: tested checkpoint shared, contracts agreed, each teammate's work merged with evidence, real flows verified separately from mocks, limitations recorded, and production changes explicitly approved. Report authorship and AI assistance according to your university's rules.

Other assignments: [Library](02_Library_Review_and_Tests.md), [Garden forms](03_Garden_Forms_and_Validation.md), [Reminders](04_Reminders_Presentation_and_Tests.md), [Info/languages](05_Info_and_Localization.md), [Setup/QA](06_Developer_Setup_and_Quality.md).
