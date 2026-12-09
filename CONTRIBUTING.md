# Contributing to DamPka

Use Flutter 3.47.6 / Dart 3.13.5 and the committed dependency lockfile. Follow the existing Figma design, preserve Android portability, and keep backend/platform code out of widgets. English is default; Khmer is an alternative.

## Start a small task

Use your own GitHub account and correctly configured Git author identity. Ask the lead to grant the repository access needed for pushing branches and reviewing PRs.

```sh
git switch develop
git pull --ff-only origin develop
git switch -c feature/your-task
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter run -d chrome -t tool/library_preview.dart
```

Read your [team assignment](docs/team_assignments/01_LEAD_Backend_and_Integration.md). Agree on shared models, localization keys and callbacks with their owner before changing them. Keep each PR focused on one working improvement; do not rebuild existing features for contribution history.

Commit explicit task paths, not every workspace file. Never include secrets, real session data, private database exports, caches or build output. The mock preview needs no production credentials. Do not deploy, modify Supabase or change catalogue publication as part of a frontend task.

## Check your work

```sh
flutter analyze --no-pub
flutter test --no-pub
node --experimental-strip-types --test supabase/tests/security.test.mjs
dart test --platform chrome test/telegram_service_web_test.dart --reporter expanded
flutter build web --release --no-pub -t tool/library_preview.dart
flutter build web --release --no-pub
```

The Node tests use synthetic data, not a live database. Both builds write `build/web`; the normal application is built last. Neither command deploys. Also test your changed screen manually, including English/Khmer and narrow layouts when relevant. Report actual results and limitations.

## Open a pull request

Push your feature branch and choose **base: develop** on GitHub. Explain the problem, changes, tests and manual reproduction steps. Add screenshots when they help review a layout change. Request a teammate with write access to review it; you cannot approve your own PR.

The `Flutter CI` workflow runs the `Flutter checks` job for PRs into `develop` or `master`, and pushes to those branches. It installs the pinned SDK, checks generated localization, runs analysis/tests and compiles both entrypoints. It has read-only repository-content permissions and uses no project secrets or deployment steps. A failed step fails the required check.

Configured branch protections are intended to require one approving review, dismiss stale approvals after changes, require approval of the latest push by someone else, resolve review conversations, pass `Flutter checks`, and keep the PR up to date with its base. Force pushes and deletion are disallowed, and administrators follow the rules too. Verify the repository settings if a rule appears missing; documentation alone does not enforce anything.

If the base moves, merge the latest base into your feature branch and push it again, resolving conflicts carefully. CI reruns and a new review may be required. Do not disable protection to bypass a failing check. Shared workflow edits must be reviewed just like code changes.

## Releases

The lead coordinates releases. `master` is the production branch; merging/pushing to it triggers Netlify. Do not open a release PR into `master` without deployment approval: Netlify can also publish a PR preview before merge.

The workflow is initially introduced on `develop`. The existing `master` source remains unchanged until an approved release carries the workflow there. The required-check rule still applies to release PRs; a PR without the workflow/check will remain blocked. Start release PRs from the reviewed development history.

The lead must explicitly confirm release readiness; an Actions green check is not release authorization or proof of live Supabase security. Offline support, publication eligibility, private-photo ownership and real two-user access require their own verification.
