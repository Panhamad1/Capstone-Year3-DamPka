# DamPka | ដាំផ្កា

A plant-care application for Cambodian home gardeners, built with Flutter for Telegram Mini Apps as a university Capstone I project.

[Website](https://dampka.netlify.app) · [Open in Telegram](https://t.me/dampka_bot/DamPka)

## Project status

DamPka is in development. The deployed app contains authentication, loading and error states, and minimal session-confirmed and catalogue-unavailable screens. On 8 December 2026, a fresh Telegram Desktop launch successfully reached **Telegram session active**. Leaving and returning to the Mini App showed verification followed by the active-session screen. Supabase DNS and both authentication endpoint preflights worked, and all eight negative live checks passed. An earlier DNS failure had cleared without application or backend changes; its original cause is unknown. Mobile, live expiry and revocation tests remain outstanding.

Plant Library, My Garden, care tracking, reminders, private photo journals and offline synchronization are planned features. They are not implemented end to end. This repository is not a production-ready release.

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
flutter pub get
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

These are separate entrypoints; their controls do not appear in the normal app.

The logout flow includes current-session and all-session confirmation, a pending state, signed-out feedback and explicit unconfirmed server revocation. The logout preview exercises the normal app with synthetic HTTP responses; it does not contact Supabase. Select success, offline, timeout, server-error, already-revoked, revoked-on-resume or expired. Production session lifetimes are unchanged. Live logout and cross-device revocation must be verified separately from this mock preview.

## Structure

```text
lib/
  data/models/       Session, error and garden response models
  data/services/     Session lifecycle and application logic
  platform/          HTTP, Telegram and platform adapters
  screens/auth/      Authentication screens and gate
  l10n/              English/Khmer messages and generated localization code
assets/fonts/        Bundled fonts and licences
web/                 Web entrypoint, manifest and icons
test/                Flutter and browser adapter tests
tool/                Local UI galleries and preserved counter example
supabase/
  functions/         Telegram verification and private API handlers
  migrations/        Existing database security migration
  tests/             Backend unit, integration and rejection checks
```

## Authentication

The client sends signed Telegram launch data to `telegram-auth`. The function verifies its signature and timestamp before issuing a random opaque session token. Only its hash is stored server-side. Flutter holds the token in memory; it is **not** a Supabase Auth JWT.

Private requests go through `dampka-api`, which checks session validity and ownership. Current actions cover session status, logout, logout-all, garden listing and individual garden reads. Public catalogue reads and private writes are not implemented.

See [backend setup and API contract](supabase/README.md). The included migration requires the existing application schema; it is not a complete clean-database bootstrap.

Never commit bot tokens, service-role keys, raw Telegram launch data, real session tokens, database dumps or private user records. The public project reference and function URL identify the backend; they are not credentials.

## Validation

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

Publish the contents of `build/web`, with `index.html` at the site root. Copy `assets/fonts/Inter-OFL.txt` and `assets/fonts/KantumruyPro-OFL.txt` into `build/web/font-licenses/` before publishing so the font licences accompany the distributed app.

The existing site, `https://dampka.netlify.app`, is connected to the `master` branch of this GitHub repository. The first Git-based production build was published successfully on 8 December 2026. Netlify reads `netlify.toml`, runs `bash tool/netlify-build.sh`, and publishes only `build/web`. The script verifies the pinned Flutter 3.47.6 revision, resolves the locked dependencies, runs analysis, Flutter tests and backend unit tests, then builds the normal app and copies the font licences. Any failing check stops deployment.

After repository linking, pushes to `master` trigger a production build automatically. Commit and push only reviewed changes that are ready to publish. Local edits alone do not deploy. Confirm the commit and Published status in Netlify; `/deployment.json` identifies the built Git commit. Browser adapter tests remain a separate Chrome check from the Validation section.

Build outputs and deployment ZIPs stay out of version control. This build needs no bot token or privileged Supabase key and does not deploy migrations or Edge Functions. If a build fails, the previous successful deployment remains live. A previous production deploy can be republished in Netlify for rollback.

For a local build-script check with an existing pinned SDK, set `DAMPKA_FLUTTER_SDK` to that SDK path and run `bash tool/netlify-build.sh` from a Bash shell. Without that override the script installs the pinned SDK under the ignored `.netlify/` folder.

## Scope and assets

The planned main tabs are Library, My Garden, Reminders and Info. Reminders are in-app; offline behavior remains to be implemented and tested. The AI plant-health scanner belongs to Capstone II.

Font provenance and SIL Open Font Licences are in [assets/fonts](assets/fonts/README.md). Catalogue research, photo sources and private user data are not bundled as database exports.
