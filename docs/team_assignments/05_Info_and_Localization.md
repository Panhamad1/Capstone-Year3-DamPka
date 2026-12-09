# Assignment 5 — Info screen and language review

> Development base: branch from the shared develop branch. The unfinished Reminders draft is preserved locally by the lead and is not part of the shared implementation.

Prepared: 9 December 2026. Owner: teammate 5 (name to assign). Difficulty: beginner; work in two small milestones.

## Project context

DamPka | ដាំផ្កា helps Cambodian home gardeners. It uses Flutter/Dart, Telegram Mini App launch authentication, Supabase PostgreSQL/Edge Functions and Netlify. The four tabs are Library, My Garden, Reminders and Info. Android portability matters; do not place browser-only APIs inside widgets.

English is the default interface and Khmer is an alternative. Older Khmer-default notes are superseded by the user's explicit decision. Interface localization already uses Flutter localization and ARB files with Inter/Kantumruy Pro fonts. Plant-care text has English source and only reviewed Khmer translations; scientific names and internal IDs are never translated.

Authentication/logout exist. Product screens mostly use local mocks; Info is currently a placeholder in the Library preview. Do not change already built screens to imply full backend persistence, offline support or a working photo journal.

## Milestone A — approved Info content and screen

Inspect the [Figma final screens](https://www.figma.com/design/VtU3RD6SKTmyco65z8MaSw?node-id=208-513) and find the current Info frame. An earlier reference is `53:38`; verify it is the final frame before using it. Do not redesign from imagination if the reference is missing.

Prepare a small content list for lead/user review:

- App purpose and Capstone I identity.
- Care-guidance disclaimer, with approved wording.
- Community Telegram link only after the lead provides the exact intended group URL; the bot/Mini App link is not automatically the community group.
- Sources/credits navigation or explanatory text using supplied information.
- Honest limitations: no AI scanner in Capstone I; no push notifications; offline behavior remains under test.

Build only the approved informational screen with callback-based navigation. Do not invent team names, university branding, group links, plant-source credits or legal promises. Do not claim all catalogue photos are approved.

Proposed new files, subject to the matching Figma reference:

- `lib/screens/info/info_screen.dart`
- `test/info_screen_test.dart`

They do not exist in the inspected tree. The lead wires the Info tab, real link opening and any application-wide settings. Your widget receives callbacks; avoid adding a platform package merely to open a link.

## Milestone B — language review and shared text ownership

Own coordinated edits to `lib/l10n/app_en.arb` and `lib/l10n/app_km.arb`. Other teammates send you requested keys and context. Keep changes small so a localization PR does not block everyone's feature work.

1. Add the Info strings and agreed teammate keys with matching names/placeholders.
2. Use localization lookups in your screen rather than hardcoded UI sentences.
3. Generate localization output using `flutter gen-l10n`; never hand-edit generated `app_localizations*.dart` files. Include generated changes according to the repository's established tracking convention.
4. Have the user review Khmer wording. Mark unresolved translation review honestly.
5. Test long text, English/Khmer fonts and missing translated catalogue text fallback with existing models; do not change research data.

Do not independently change `lib/main.dart` to implement global language selection or preference storage. Agree the locale callback with the lead. Changing language must not repeat Telegram sign-in or clear the garden.

## Local workflow

Wait for the lead's tested `develop` checkpoint; current Reminders drafts are unfinished. Use the team's pinned Flutter SDK and run:

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter analyze
flutter test test/info_screen_test.dart
```

The Info test command applies after creating the file. Use widget tests first; the lead adds the mock preview route. After wiring, run `flutter run -d chrome -t tool/library_preview.dart` and select Info. Currently that tab only shows a placeholder notice.

Expected results: approved content appears; separate actions invoke the correct callbacks; no fake group URL opens; English/Khmer text fits at 320px/390px and double text size; users can scroll to the last action. Generated localization files compile. Review existing screens after ARB changes to detect missing keys.

## Boundaries, branch and done

Branch `feature/info-localization` from the agreed `develop` checkpoint; PR into `develop`. Reserve shared navigation, backend, settings persistence, dependencies and Netlify for the lead. Do not publish, upload photos, alter catalogue records or expose credentials. Use your own Git identity and commit actual work.

Deliver a small Info PR, then a separate language-review PR if needed. Each explains the content approval, strings changed, tests run and outstanding Khmer review. The lead runs full tests/builds and connects the screen. Your report contribution should explain localization, fallback behavior and layout checks you actually performed.

See [shared integration rules](01_LEAD_Backend_and_Integration.md).
