# Assignment 6 — Developer setup and regression testing

> Development base: branch from the shared develop branch. The unfinished Reminders draft is preserved locally by the lead and is not part of the shared implementation.

Prepared: 9 December 2026. Owner: teammate 6 (name to assign). Difficulty: beginner first; CI is an optional next supported issue.

## Project and current status

DamPka | ដាំផ្កា is a Flutter Web Telegram Mini App hosted on Netlify. Supabase PostgreSQL and Edge Functions handle shared/private data and authentication; private photo Storage is future integration work. English default, Khmer alternative. Main tabs: Library, My Garden, Reminders and Info. No AI scanner or push notifications in Capstone I.

Real authentication/logout have been tested, including user-confirmed phone re-sign-in after revocation. Library, setup, My Garden and tracker are local mocks. Reminders has incomplete draft integration. Do not turn old documentation or a passing mock test into a claim of production readiness.

Your first responsibility is to make another teammate's setup reproducible and record useful regression evidence. You do not need database credentials, Docker or live Supabase access for the initial task.

## First small task — clean-clone instructions

After the lead publishes a tested non-production checkpoint, clone it into your own development directory using your own GitHub account. Do not copy the lead's SDK, caches, `.env`, browser storage or workspace.

Write `docs/development/Getting_Started.md` (proposed new file) covering:

1. Git, Chrome and the repository's pinned Flutter 3.47.6 / Dart 3.13.5 setup. Ask the lead if the pin is unavailable; do not silently upgrade it.
2. The exact agreed checkpoint/base branch and how to create a feature branch.
3. Dependency resolution, localization generation and local mock preview launch.
4. Normal entrypoint versus mock preview behavior.
5. Tests, common setup errors and whom to ask.

```sh
flutter --version
flutter doctor
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter run -d chrome -t tool/library_preview.dart
```

Normal `flutter run -d chrome` uses `lib/main.dart`; outside Telegram it should request a Telegram launch. The Library preview uses synthetic responses and no real sign-in. Its temporary entries reset on restart/refresh. These are different behaviors, not contradictory test results.

The repository's existing security migration is not a complete empty-database bootstrap. Do not claim Docker plus that migration reproduces the live backend. Local Supabase setup is a separate lead-owned milestone.

## Second task — a short regression checklist

Create `docs/testing/Regression_Checklist.md` (proposed) with expected result, actual result, date, commit, platform and tester for each case. Use PASS, FAIL, BLOCKED or NOT RUN. Avoid screenshots containing personal information or tokens.

Include:

- Library search, combined filters, clear/reset, no matches and error.
- Details preserve selected plant identity and show pending/missing data honestly.
- Add Garden with a chosen interval and with Off.
- Add the same plant twice: independent entries.
- Failed/lost-response save then retry: input retained, no duplicate.
- Record observation versus watering: separate history items.
- Edit one personal plan without affecting another entry.
- Stop reminders while retaining history; delete only a disposable mock entry.
- English/Khmer, narrow layout, large text and keyboard scrolling.
- Reminders and Info only after their routes are integrated; mark BLOCKED beforehand.

For Reminders, upcoming tasks must remain visible when nothing is due now. For private access, the mock expired/forbidden screens must hide entries; real two-user isolation and expiry/revocation require lead-controlled backend tests and separate evidence.

Do not fix other teammates' feature files immediately. File a small issue with reproducible steps and expected/actual behavior, then coordinate with its owner.

## Optional third task — CI proposal, with lead help

There is no `.github/` workflow directory in the inspected tree. Propose a small `.github/workflows/flutter-checks.yml` PR after onboarding succeeds. It should run on the agreed development PRs and validate the pinned SDK, locked dependencies, localization, analysis, tests and both web entrypoints. Use a Chrome-capable runner if adding browser-specific tests.

```sh
flutter analyze --no-pub
flutter test --no-pub
flutter build web --release --no-pub
flutter build web --release --no-pub -t tool/library_preview.dart
```

Each build writes `build/web`; do not upload the final preview output as production. Backend synthetic tests can be a separately agreed check using the repository's Node version. No CI step should deploy, run live SQL tests or require privileged credentials. Workflow checks do not automatically protect branches: the lead must separately configure and verify review/check requirements if approved.

Do not change `netlify.toml` or `tool/netlify-build.sh`. Netlify already performs checks when production builds; PR checks are needed earlier. Pushes to `master` trigger production deployment, so never push there yourself. Check non-production deployment behavior with the lead before publishing any branch.

## Ownership and completion

Branch `chore/developer-onboarding` from the agreed `develop` checkpoint. Own only the new onboarding/checklist documents initially; propose CI separately. Existing root README changes require lead coordination because its status is stale. Keep setup documentation free of credentials and AI conversation logs; nested developer/testing docs are legitimate project documentation.

Done: a clean clone runs successfully, exact evidence is recorded, another teammate can follow the guide, and a small PR into `develop` is reviewed. Report actual failures without editing the results to look successful. You also contribute your setup/testing section to the capstone report under your own authorship.

See [lead integration plan](01_LEAD_Backend_and_Integration.md). These assignments do not authorize deployment or database changes.
