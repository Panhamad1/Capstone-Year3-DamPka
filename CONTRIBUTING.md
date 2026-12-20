# Contributing to DamPka

Read [README.md](README.md) for project status, then your [GitHub issue](https://github.com/Panhamad1/Capstone-Year3-DamPka/issues) for the task, allowed files and acceptance criteria. This guide covers setup and contributions. Current assignments and acceptance criteria are in GitHub Issues. Issues #1–#5 also link to the archived assignment guides for historical context.

DamPka targets Flutter Web inside Telegram. Keep Android portability, follow the existing Figma design and keep backend/platform code out of widgets. English is default; Khmer is the alternative. Reuse existing features rather than rebuilding them.

## Prerequisites and first run

Install Git, Google Chrome and Flutter **3.47.6**, which includes Dart **3.13.5**, using official sources. VS Code with the Flutter/Dart extensions is recommended. Keep the committed dependency lockfile; do not silently upgrade the SDK or dependencies to work around an error.

The mock preview needs no Docker, database exports, real Telegram sign-in or privileged credentials. Local backend unit tests additionally need Node.js; CI uses **24.12.0**.

```sh
git clone --branch develop https://github.com/Panhamad1/Capstone-Year3-DamPka.git
cd Capstone-Year3-DamPka
flutter --version
flutter doctor
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter run -d chrome -t tool/library_preview.dart
```

Run project commands from the directory containing `pubspec.yaml`, with Flutter on your PATH. Android-specific doctor warnings do not necessarily block the web preview if Chrome works. Report relevant errors rather than changing unrelated platform settings.

Use the local address printed by Flutter. Another developer's localhost URL points to their computer, not yours. In the preview:

1. Click **Reply: design examples**, then try Library search, filters and plant details.
2. Choose **Add to My Garden**, enter details/conditions and select a personal check interval or Off.
3. Save and open the care tracker. A check observation and watering are separate records.

**Garden view** and **Garden save** simulate display/save outcomes. These controls are development-only. This garden/catalogue flow uses temporary mock data; refreshing/restarting clears garden entries. Reminders and Info remain placeholder routes until integrated. A mock save does not prove Supabase persistence or authorization.

Normal `flutter run -d chrome` uses the authentication entrypoint and requests a Telegram launch in a normal browser. That differs from the mock preview and is not a setup failure. Press `q` in the Flutter terminal to stop the preview.

## Start a small task

Use your own GitHub account. Ask the lead for repository access needed to push branches and review PRs. Check your Git identity before committing:

```sh
git config user.name
git config user.email
```

If needed, set these locally using `git config user.name` and `git config user.email` followed by your actual name and GitHub-verified or GitHub-provided no-reply email. Do not use another person's identity.

```sh
git switch develop
git pull --ff-only origin develop
git switch -c feature/your-task
```

Replace `feature/your-task` with your issue's branch name. Create it once; later use `git switch` without `-c` to return to it. Confirm setup works and summarize your task before implementing it.

Only edit files allowed by your issue. Agree on shared models, localization keys and callbacks with their owner before changing them. Backend, authentication, shared services, routing and final integration are coordinated by the lead. Keep each PR focused on one working improvement. Keep unknown plant facts, sources, photo licences and translations honestly marked pending.

Commit explicit task paths, not every workspace file. Never include secrets, real session data, private database exports, caches or build output. Do not deploy, modify Supabase or change catalogue publication as part of a frontend task. Coordinate dependency changes with the lead.

## Check your work

For code changes, run your issue's focused tests after creating any new test file, then analysis and the full Flutter suite. Full validation commands are:

```sh
flutter analyze --no-pub
flutter test --no-pub
node --experimental-strip-types --test supabase/tests/security.test.mjs
dart test --platform chrome test/telegram_service_web_test.dart --reporter expanded
flutter build web --release --no-pub -t tool/library_preview.dart
flutter build web --release --no-pub
```

The Node tests use synthetic data, not a live database. Both builds write `build/web`; build the normal application last. Neither command deploys. Also test your changed screen manually, including English/Khmer, narrow layouts, scrolling and keyboard visibility when relevant. Report actual results and limitations.

For document-only changes, perform content/link/scenario checks instead of adding unrelated widget tests. Existing CI still runs on the PR. Do not claim an unbuilt screen or untested device works.

If a command fails, report the command, relevant error, expected/actual behavior and platform, without credentials or personal data. Do not disable tests or relax security to hide a failure.

## Commit and push your feature branch

Inspect your changes:

```sh
git status
git diff
```

Stage explicit task files, inspect `git diff --cached`, and use a commit message describing the actual change. Example for a completed issue #1 test file:

```sh
git add test/library_search_validation_test.dart
git diff --cached
git commit -m "Test search Unicode limits and recovery"
git push -u origin feature/library-search-validation
```

Use your task's actual paths, message and branch rather than copying this example unchanged. Avoid blindly staging the entire workspace. Push your feature branch, never directly to `develop` or `master`.

## Open a pull request

On GitHub, select **Compare & pull request** for your branch. Verify **base: develop** and **compare: your feature branch**; do not accept the default `master` target. Include the relevant `Closes #N` reference, replacing `N` with your issue number, and do not close unrelated issues.

Explain what changed and why, exact test commands/outcomes, manual checks performed and remaining limitations. Add screenshots when they help review a layout change, without personal data. Request another teammate with repository write access to review it; you cannot approve your own PR. Explain your contribution in your own words and follow university rules on acknowledging AI assistance.

The `Flutter CI` workflow runs `Flutter checks` for PRs into develop/master and pushes to those branches. It installs the pinned SDK, checks generated localization, runs analysis/tests and builds both entrypoints. It has read-only repository-content permissions and uses no project secrets or deployment steps. A failed step fails the required check.

Both branches are protected: one approving review, stale approval dismissal after changes, approval of the latest push by someone else, resolved review conversations, passing `Flutter checks`, and an up-to-date branch are required. Force pushes and deletion are disallowed, including for administrators. Verify repository settings if a rule appears missing; documentation alone does not enforce anything. A green check does not replace review or authorize a release.

## Respond to review and keep your branch current

Make review changes on the same feature branch, test, commit and push normally. The PR updates automatically and may need new approval. If the base moves, first commit your work, then merge the latest base into your branch. Example for issue #1:

```sh
git fetch origin
git switch feature/library-search-validation
git merge origin/develop
```

Replace the branch with yours. If conflicts appear, coordinate with the file owner/lead; do not discard another teammate's changes. After resolving and committing the merge, rerun relevant checks and push normally. Do not force-push or disable protection to bypass a failing check. Shared workflow edits require review too.

Coordinate merging with the lead once all requirements pass. For your next issue, start from an updated develop and create a new feature branch.

## Releases

The lead coordinates releases. `master` is the production branch; merging/pushing to it triggers Netlify. Do not open a release PR into master without deployment approval: Netlify can also publish a PR preview before merge.

The workflow is initially introduced on develop. Existing master source stays unchanged until an approved release carries it there. The required-check rule still applies to release PRs; a PR without the workflow/check remains blocked. Start release PRs from the reviewed development history.

The lead must explicitly confirm release readiness. An Actions green check is not proof of live Supabase security. Offline support, publication eligibility, private-photo ownership and real two-user access need their own verification. Never upload build output as part of an ordinary contribution.
