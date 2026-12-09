# DamPka | ដាំផ្កា

A plant-care application for Cambodian home gardeners, built with Flutter for Telegram Mini Apps as a university Capstone I project.

[Website](https://dampka.netlify.app) · [Open in Telegram](https://t.me/dampka_bot/DamPka)

## Project status

DamPka is in development. The development branch includes a tested mock product flow while retaining the existing authentication entrypoint. It is not a production-ready release.

| Area | Implemented | Remaining |
| --- | --- | --- |
| Authentication | Telegram launch verification, session checking, logout and logout-all | Further live expiry/device testing |
| Library | Mock loading/error/empty states, search, five-category filters, details and credits placeholders | Real published catalogue/detail integration and pagination |
| My Garden | Mock setup, personal intervals, garden states and independent entries | Owned backend persistence |
| Care tracker | Mock plans, tasks, separate observation/watering records, notes, checklist/milestones, settings and stop/delete flows | Secure real writes and cross-device persistence |
| Reminders | Existing task-date calculations support garden summaries | Dedicated tab remains unfinished on a separate work branch |
| Info, private photos, offline synchronization | Planned | Implementation and verification |

The hosted application contains authentication/logout and minimal session-confirmed/catalogue-unavailable destinations. It does not contain this development preview. Earlier live testing included Telegram Desktop sign-in and user-confirmed phone sign-in, logout-all revocation and fresh re-sign-in. Natural live session expiry remains unverified; local mocks do not prove live authorization.

The last recorded catalogue inspection found 30 plants, none published, and no approved reference photos or active care templates. That is historical evidence, not a fresh database audit. Do not publish records or activate pending advice merely to fill screens.

## Team development

- `master` is the production branch. Pushing it triggers Netlify deployment.
- `develop` is the shared development branch. Create your feature branches from it.
- The lead's local `wip/reminders-draft` branch preserves unfinished Reminders code separately. It is not shared on GitHub and must not be merged wholesale into `develop`.
- Submit small reviewed pull requests into `develop`. See [contribution instructions](CONTRIBUTING.md) for build checks, reviews and release boundaries.

Read [CONTRIBUTING.md](CONTRIBUTING.md) for setup, branches, tests and pull requests. Individual tasks and acceptance criteria are maintained in [GitHub Issues](https://github.com/Panhamad1/Capstone-Year3-DamPka/issues). The lead coordinates backend, shared interfaces, navigation and releases; broader assignment notes are shared separately from the source repository.

Netlify settings checked on 9 December 2026: production branch `master`, branch deploys set to production only, and Deploy Previews enabled for pull requests against production/deployable branches. A direct push to `develop` does not meet those deployment rules. Recheck if settings change; do not open a release PR into `master` without deployment approval. No deployment is needed to run the mock preview.

New teammates can start with:

```sh
git clone --branch develop https://github.com/Panhamad1/Capstone-Year3-DamPka.git
cd Capstone-Year3-DamPka
git switch -c feature/your-task
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter run -d chrome -t tool/library_preview.dart
```

Use your own GitHub account and Git author identity. After testing, commit only your task files, push your feature branch and open a pull request with **base: develop**. Before starting another task, switch to `develop`, run `git pull --ff-only origin develop`, and create a new feature branch. Do not push directly to `master` or commit local credentials, caches or build output.

## Technology

- Flutter / Dart, targeting web first.
- Telegram Mini App SDK for signed launch data.
- Supabase PostgreSQL and Edge Functions for server-side identity and authorization.
- Netlify web hosting with a pinned Flutter build configuration for Git-based deployments.
- Flutter localization with English as the default and Khmer as an alternative.
- Bundled Inter and Kantumruy Pro fonts.

Platform scaffolds are retained for portability. Native Telegram sign-in is not implemented or verified.

## Run locally

The development environment uses Flutter **3.47.6** with Dart **3.13.5**. The package requires Dart `^3.13.5`; application dependencies are locked in `pubspec.lock`.

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter run -d chrome
```

A normal browser visit shows **Please open through Telegram**, because it has no signed Telegram launch data. Private access requires a fresh launch through the registered Mini App and a valid server-issued session. Public catalogue browsing currently displays an unavailable state.

Development galleries use mock data and make no real sign-in request:

```sh
flutter run -d chrome -t tool/auth_preview.dart
flutter run -d chrome -t tool/session_preview.dart
flutter run -d chrome -t tool/logout_preview.dart
```

The product preview needs no real Telegram sign-in or privileged credentials:

```sh
flutter run -d chrome -t tool/library_preview.dart
```

In that preview:

1. Click **Reply: design examples** to load illustrative mock plants.
2. Try search and filters, select a plant and choose **Add to My Garden**.
3. Create an empty personal plan, enter details/conditions, choose an interval or Off, and save.
4. Open the entry in My Garden to try the care tracker, records, notes and plan editing.
5. Use **Garden view** for saved/sample/empty/loading/error/expired/forbidden scenarios and **Garden save** for success/failure/lost-response/expired scenarios.

Reminders and Info currently show placeholder actions. Sample illustrations are design examples, not approved catalogue photographs. All garden changes in this preview are temporary in-memory data: refreshing/restarting clears them. No real garden is saved, photo uploaded or cloud synchronization performed.

These are separate entrypoints; their controls do not appear in the normal app. Use the same pinned SDK and committed lockfile as the team. Run commands from the repository root; do not upgrade dependencies to fix an unrelated setup error.

The logout flow includes current-session and all-session confirmation, a pending state, signed-out feedback and explicit unconfirmed server revocation. The logout preview exercises the normal app with synthetic HTTP responses; it does not contact Supabase. Select success, offline, timeout, server-error, already-revoked, revoked-on-resume or expired. Production session lifetimes are unchanged. Real session-security tests must be recorded separately from this mock preview.

## Structure

```text
lib/
  data/models/       Session, catalogue, garden and care models
  data/services/     Session lifecycle and testable application logic
  platform/          HTTP, Telegram and platform adapters
  screens/auth/      Authentication screens and gate
  screens/library/   Library, details and garden setup
  screens/garden/    My Garden and care tracker
  l10n/              English/Khmer messages and generated localization code
assets/fonts/        Bundled fonts and licences
assets/*_ui/         Figma interface artwork and provenance notes
web/                 Web entrypoint, manifest and icons
test/                Flutter and browser adapter tests
tool/                Local previews, synthetic fixtures and build script
supabase/
  functions/         Telegram verification and private API handlers
  migrations/        Existing database security migration
  tests/             Backend unit, integration and rejection checks
```

## Authentication

The client sends signed Telegram launch data to `telegram-auth`. The function verifies its signature and timestamp before issuing a random opaque session token. Only its hash is stored server-side. Flutter holds the token in memory; it is **not** a Supabase Auth JWT.

Private requests go through `dampka-api`, which checks session validity and ownership. Existing actions cover session status, logout, logout-all, garden listing and individual garden reads. Public catalogue reads and private writes are not implemented on that gateway. The local `PlantLibraryApi` adapter targets a proposed `plant-library` contract; its presence does not establish a deployed endpoint. The Library preview injects a mock HTTP client.

See [backend setup and API contract](supabase/README.md). The included migration requires the existing application schema; it is not a complete clean-database bootstrap.

Never commit bot tokens, service-role keys, raw Telegram launch data, real session tokens, database dumps or private user records. The public project reference and function URL identify the backend; they are not credentials.

## Validation

GitHub Actions runs the [Flutter CI workflow](.github/workflows/flutter-checks.yml) for pull requests into `develop`/`master` and pushes to those branches. Its `Flutter checks` job runs analysis, localization verification, Flutter/backend/browser tests and both web builds. The workflow does not deploy or use Supabase credentials. Branch protection requires the check and a teammate review; see [CONTRIBUTING.md](CONTRIBUTING.md).

```sh
flutter analyze --no-pub
flutter test --no-pub
dart test --platform chrome test/telegram_service_web_test.dart --reporter expanded
node --experimental-strip-types --test supabase/tests/security.test.mjs
```

Node tests use synthetic credentials and do not contact Supabase or Telegram. Live rejection checks and SQL integration tests are separate, explicitly controlled operations.

## Web build and deployment

```sh
flutter build web --release
```

Also compile the development preview when changing its features:

```sh
flutter build web --release --no-pub -t tool/library_preview.dart
```

Both commands overwrite `build/web`. After building the preview, rebuild the normal entrypoint before any approved production packaging. Do not upload preview output as the real application. A successful build does not replace repository-wide analysis; both must pass.

Publish the contents of `build/web`, with `index.html` at the site root. Copy `assets/fonts/Inter-OFL.txt` and `assets/fonts/KantumruyPro-OFL.txt` into `build/web/font-licenses/` before publishing so the font licences accompany the distributed app.

The existing site, `https://dampka.netlify.app`, is connected to the `master` branch of this GitHub repository. The first Git-based production build was published successfully on 8 December 2026. Netlify reads `netlify.toml`, runs `bash tool/netlify-build.sh`, and publishes only `build/web`. The script verifies the pinned Flutter 3.47.6 revision, resolves the locked dependencies, runs analysis, Flutter tests and backend unit tests, then builds the normal app and copies the font licences. Any failing check stops deployment.

After repository linking, pushes to `master` trigger a production build automatically. Commit and push only reviewed changes that are ready to publish. Local edits alone do not deploy. Confirm the commit and Published status in Netlify; `/deployment.json` identifies the built Git commit. Browser adapter tests remain a separate Chrome check from the Validation section.

Build outputs and deployment ZIPs stay out of version control. This build needs no bot token or privileged Supabase key and does not deploy migrations or Edge Functions. If a build fails, the previous successful deployment remains live. A previous production deploy can be republished in Netlify for rollback.

For a local build-script check with an existing pinned SDK, set `DAMPKA_FLUTTER_SDK` to that SDK path and run `bash tool/netlify-build.sh` from a Bash shell. Without that override the script installs the pinned SDK under the ignored `.netlify/` folder.

## Scope and assets

The main tabs are Library, My Garden, Reminders and Info. Reminders are in-app only. Conditions are saved without calculating an interval; users choose their own check intervals. Observations and watering remain separate records. Unreviewed templates and fertilizer advice stay inactive. Offline behavior remains to be implemented and tested. The AI plant-health scanner belongs to Capstone II.

Font provenance and SIL Open Font Licences are in [assets/fonts](assets/fonts/README.md). Catalogue research, photo sources and private user data are not bundled as database exports.
