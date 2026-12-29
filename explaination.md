# DamPka | ដាំផ្កា • Capstone I handoff

**30 December 2026 · Live and ready for a guided online demo.** Open [DamPka in Telegram](https://t.me/dampka_bot/DamPka). Use the [public Library](https://panhamad1.github.io/Capstone-Year3-DamPka/) as a backup for browsing. Private features require a verified Telegram session. [Pull the source from master](#pull-and-run-locally).

**The point to demonstrate** — Two pots can share a plant name. Each has its own care plan, history and photo journal. Changing one pot leaves the other pot and the shared Library unchanged.

## Live release and evidence

| Component | Verified result |
| --- | --- |
| Source | [Master 6cd8c48](https://github.com/Panhamad1/Capstone-Year3-DamPka/commit/6cd8c4814ef6f6dbe1d32716298c77622ab565aa) is the application source used for this release. [Master CI](https://github.com/Panhamad1/Capstone-Year3-DamPka/actions/runs/52586216866) passed after [PR 14](https://github.com/Panhamad1/Capstone-Year3-DamPka/pull/14) and [PR 15](https://github.com/Panhamad1/Capstone-Year3-DamPka/pull/15). Later documentation commits do not change the deployed app. |
| Web app | [GitHub Pages deployment](https://github.com/Panhamad1/Capstone-Year3-DamPka/actions/runs/52621557767) published `gh-pages` commit `81f70c5`. Chrome received the release JavaScript with SHA-256 prefix `d5f4de3110ce`. The named Mini App uses GitHub Pages. Netlify hosts older builds. |
| Backend | Supabase reported `capstone` version 5 active. The additive migration upgraded the existing journal in place. The protected journal functions deny direct execution by anonymous and authenticated client roles. The bucket remains private. |
| Quality checks | Flutter analysis was clean. Local results were 367 Flutter tests, 93 backend tests, five Chrome adapter tests and one Deno runtime test. Both Edge entry points type-checked. A clean checkout built successfully. Staging and production-candidate packages passed their checks. |
| Library | Live Chrome loaded 20 then 10 plants automatically. All 30 main and 42 dedicated stage files matched the release hashes and catalogue assignments. The five [phone checklist](#phone-checklist) examples displayed their labelled references in Chrome. |
| Offline and reconnect | In live Chrome, disconnecting after opening Pothos allowed the profile to reopen read-only. Retry after reconnecting restored the online profile and Add action. Local tests also checked search and filtering after a complete load. A fresh launch needs internet. Cached images may be unavailable. There are no offline private writes or background sync. |
| Privacy and sync | Two independent production API sessions for one synthetic account saw the same garden and identical uploaded bytes. Repeating the upload reused its photo ID. A second account received 404, a signed-out read received 401 and the public object URL was denied. The test garden had 12 copied tasks. |
| Deletion and retention | After deletion, the second session immediately received 404. Its list was empty and usage returned to zero. A cleanup batch removed four disposable files while a retained test photo was still readable. The [workflow run](https://github.com/Panhamad1/Capstone-Year3-DamPka/actions/runs/52621651523) cleared the remaining queue. No test accounts or pending uploads remained. The existing private photo retained its storage version, size and garden association. Its contents were not opened. |

### What the photo limits mean

- Up to **10 photos per entry**, **50 per account** and **25 MiB per account**. Pending and ready photos count. Deleting a photo frees its allowance immediately.
- Up to **five new upload reservations per rolling minute** and **20 per rolling 24 hours**. Production rejected the sixth upload with HTTP 429. Tests of the other limits used temporary database reservations in a transaction that was rolled back.
- The picker leaves small images unchanged and compresses larger ones locally toward 500,000 bytes. The server accepts JPEG or PNG up to 5 MiB and 16 megapixels. There is no plant-only classifier. Use non-personal photos you have permission to share.
- The [cleanup workflow](.github/workflows/photo-cleanup.yml) is enabled for minutes 17 and 47 each hour. A run handles up to 20 eligible paths. Failed jobs stay queued for retry. Immediate loss of access and later physical deletion are separate. The verified run was triggered manually. Scheduled execution can be delayed, so avoid promising a deletion deadline. See the [operating notes](supabase/production/photo-limits.md).

### Figures to use in the defense

| Topic | What to say |
| --- | --- |
| Plant photographs | **72 files** cover **107 stage views**. Of those views, 42 use dedicated photos, 10 reuse a reviewed main photo showing flowers or fruit and 55 explicitly show a general plant reference. The [inventory](docs/audit/current/stage-photos.csv) lists every view. The original five examples are a subset of the 55. |
| Khmer | The interface has 533 matching English and Khmer message keys. All 30 plants have Khmer names. Detailed care content stays in English where reviewed translations are unavailable. Automated checks cannot establish wording quality. |
| Test claims | The older 17-slide deck and its 20/20 result describe an earlier local run. Use the release counts above separately. A passing build measures software behavior. Formal user acceptance still needs participant evidence. |
| Devices | The owner confirmed iPhone-to-laptop sync on the earlier build. The new release passed independent API-session tests. A fresh physical iPhone and laptop comparison remains open. |
| Scope | Capstone I delivers a Flutter web Mini App with in-app reminders. AI scanning belongs to Capstone II. Standalone phone apps and push notifications are outside this release. |

## Demo in five minutes

1. **Library** — Scroll through the 30 approved plants. Search for Blue Daze (PLANT-026), try a filter and open a photo credit. Compare Hoya Flower / fruit with Young to explain the pending-stage label.
2. **My Garden** — Open a saved plant and show its personal care plan. Each entry receives its own tasks, so edits leave other entries and the catalogue unchanged.
3. **Care and reminders** — Show the separate observation and watering history, then the next check in Reminders. Reminders refresh in the app. There are no push notifications.
4. **Private photos** — Open the same garden entry on both devices with the same Telegram account. Reopen **Private photos** to fetch the saved image. Choosing an image previews it. Tapping **Upload photo** saves it.
5. **Info** — Switch between English and Khmer. Plant descriptions fall back to English when reviewed Khmer text is missing. The tutorial button opens DamPka Official. Verify the walkthrough is posted before presenting it.

Use the [earlier audit results](#audit-results) for test evidence and [the sign-off list](#what-remains-before-the-team-signs-off) for outstanding reviews. Offline use is limited. Standalone phone apps and the AI scanner are outside Capstone I.

## Explore the code together

Start with one action, such as opening a saved photo, and follow it from the screen to the server.

| Question | Where to look |
| --- | --- |
| How does Flutter start and display the four tabs? | [main.dart](lib/main.dart) creates the app and connects services. [Capstone home](lib/screens/app/capstone_home.dart) handles navigation. |
| How does a plant reach My Garden? | Follow [Library results](lib/screens/library/library_results_screen.dart) to [plant details](lib/screens/library/plant_details_screen.dart) and [garden setup](lib/screens/library/garden_setup_flow.dart). |
| Where are care tasks, history and reminders displayed? | Start in [My Garden](lib/screens/garden/my_garden_screen.dart), then compare the [plan editor](lib/screens/garden/private_care_plan_editor.dart), [history](lib/screens/garden/private_care_history_view.dart) and [reminders](lib/screens/garden/private_reminders_view.dart). |
| How does photo sync work? | The [journal](lib/screens/garden/private_photo_journal_view.dart) requests photos for a garden entry. Follow the [session service](lib/data/services/session_service.dart) into the [HTTP adapter](lib/platform/session_api.dart) and search for `garden-photos` in the [Supabase handler](supabase/functions/capstone/handler.ts). Both devices request the owner's saved data from the server. |
| Where do I check privacy and language behavior? | Read the [authentication gate](lib/screens/auth/authentication_gate.dart) for session changes. Compare the [English](lib/l10n/app_en.arb) and [Khmer](lib/l10n/app_km.arb) interface strings. |

## Main app launch

BotFather confirmed the Web App URL for **DamPka** under `@dampka_bot` is `https://panhamad1.github.io/Capstone-Year3-DamPka/`. Close the previous window and reopen [the named Mini App](https://t.me/dampka_bot/DamPka). Opening GitHub Pages directly shows the public Library and requires Telegram for private actions.

To reproduce the static package, use the production-candidate build, keep its Flutter assets and font licences, set the HTML base path to `/Capstone-Year3-DamPka/` and include an empty `.nojekyll` file. Publish only that static directory on gh-pages. No repository sources or server credentials belong in it.

## Earlier testing and demonstration notes

The results below keep their original testing environments. Use an isolated test account for destructive checks.

[Open DamPkaStaging in Telegram](https://t.me/dampka_bot/DamPkaStaging?startapp=dampka_stage) · [Earlier staging Library](https://dampka-staging.netlify.app/) · [Live Mini App](https://t.me/dampka_bot/DamPka) · [Handoff branch](https://github.com/Panhamad1/Capstone-Year3-DamPka/tree/feature/capstone-i-handoff)

Use staging for test writes. The browser link alone gives access to the public Library. Private features on staging require a verified Telegram session and staging access.

## Navigation and app switching

The branch includes a continuous Library and fixes for losing your place in the Library or private journal after an app switch. The GitHub Pages build includes these changes. The Netlify sites still have the older navigation. On the updated build, scroll from the first card to the last plant, Chili Pepper. Open it, switch away and come back. After a successful session check, **Back** should return to the same row. Repeat from **Info**. A brief spinner is normal while access is checked.

Choose a private photo, enter a caption, switch away and return. Check that the preview and caption reappear after verification without uploading automatically. Once you save and reopen the photo, switching away and back should fetch a fresh copy. If you deleted it from another session, you should return to the journal instead.

Position is held in memory. Closing the Mini App or having the phone unload the web page can still start a fresh session. A failed check, expiry or sign-out removes the private screen. Save care edits before switching away since the care editor can clear unsaved fields when it locks.

## Practice with staging test data

1. Open the staging link **inside Telegram**. Confirm you opened **DamPkaStaging** before writing test data. The older Netlify build may lack the yellow banner. Select **Library**, search for Pothos, open it and choose **Add to My Garden**. Give the entry a nickname and save it.
2. Open **My Garden** and select the entry. Use **Edit care plan**, change a task and tap **Save care plan**. Each garden entry has its own copy.
3. Use **Record check** for observations. Use **Record watering** only when watering happened. Set a personal reminder interval and reopen **Reminders** to see the next check. Reminders appear in the app when opened or refreshed. There are no push notifications.
4. Open **Private photos → Add photo → Choose a garden photo**. Select a small test JPEG or PNG (up to 5 MB and 16 megapixels). The system picker opens outside the form. Return to the preview, scroll if necessary, and tap **Upload photo**. Selecting a picture alone does not upload it. Reopen the journal and confirm the saved image before removing your test data.
5. Try **Info → Language preferences → ខ្មែរ**. Return to English the same way. The tutorial button opens **DamPka Official**. This walkthrough is a draft the group owner can review before posting.

## Earlier revisions and environments

- Earlier tested application commit [`399a81d`](https://github.com/Panhamad1/Capstone-Year3-DamPka/commit/399a81de0ee99079c53743d05db0a061876bc15e). The [last handoff commit](https://github.com/Panhamad1/Capstone-Year3-DamPka/commits/feature/capstone-i-handoff/explaination.md) adds this report and screenshots. After pulling, run `git log -1 --format=%H -- explaination.md` to print the report revision.
- Netlify staging deploy `6b2ac2f0d1955a1c0604350d` serves the photo-picker fix at `baa53b6`. Staging `main.dart.js` has SHA-256 prefix `107341dd1af5`. The live bundle retained prefix `60a6df7d38c0`. Production was read-only during that earlier audit. No changes to BotFather, production settings, `master` or `develop`.
- The old staging Library included synthetic examples, lacked the approved gallery and had the old identity for PLANT-026. The staging database now has the reviewed Blue Daze correction and a separate public gallery. The hosted Library excludes fixtures before counting and paging. The private journal bucket stays private.
- The handoff adds a localized staging banner, clears the bottom navigation above the Netlify badge and links the orchid article's licence statement. The older Netlify deployment predates these changes.

## Audit results

This table preserves earlier test runs. For the current deployment, use [Live release and evidence](#live-release-and-evidence).

**Pass** means the stated environment was tested. **Fail** describes an observed shortfall. **Blocked** identifies missing access or evidence. Chrome dimensions describe browser viewports. The private browser tests used synthetic sessions with the hosted staging API. The Telegram Desktop launch used a real signed-in account.

| Check | Result | Environment and evidence |
| --- | --- | --- |
| Telegram launch and My Garden | Pass | Windows Telegram Desktop, Saved Messages → DamPka Staging. The webview opened `dampka-staging.netlify.app` with the staging parameter. My Garden finished loading and showed “Your garden is empty”. |
| Session privacy | Pass | Hosted staging API. Anonymous, expired and logged-out sessions returned 401 for garden and photo reads. A different test user saw an empty garden, got 404 for the owner's plan and photo, and could not save plan changes. |
| Same account after reopening | Pass | Separate Chrome contexts and fresh staging sessions. The owner saw two entries and recovered the photo. The second test account saw an empty garden. |
| Earlier staging photo comparison | Blocked | Staging had no saved phone photo to compare on the laptop. The later owner-confirmed production result is recorded under [Main app launch](#main-app-launch). |
| Approved Library | Pass | Staging and live public APIs. 20 + 10 unique profiles, no further page, 30 distinct IDs. Pothos and Blue Daze each returned one result. Indoor (on table) returned 5, Easy 17, both 3, a missing name 0. PLANT-026 is Blue Daze (*Evolvulus glomeratus*). |
| Continuous Library | Pass | Local release JavaScript (`4d02a1b0da99`) with the hosted staging catalogue. At 390 × 780, [Chrome](docs/audit/2026-12-29/chrome-scroll-last.png) and [WebKit](docs/audit/2026-12-29/webkit-scroll-retry.png) reached all 30 cards with no page buttons. [Narrow Chrome](docs/audit/2026-12-29/chrome-small-scroll-last.png) at 320 × 568 also reached all 30 in a single column above the tabs and badge. Simulating a 503 on the second request in WebKit kept the first 20 cards. Retry fetched the final ten. Flutter tests also cover filters, late results and duplicate prevention. |
| Return from another app | Pass | Local Chrome and WebKit with simulated Telegram sign-in and visibility changes. The last row, [Chili Pepper details](docs/audit/2026-12-29/chrome-scroll-details.png) and Info survived three returns with one launch and no repeat list requests. Flutter tests covered hidden dialogs, rapid switches and revoked access. A catalogue regression test excludes the old design-preview notice about missing photos. |
| iPhone app-switch test on Netlify staging | Blocked | The staging update was blocked by Netlify credits. Browser simulations and the live photo sync check do not verify every iPhone app-switch scenario. |
| Images and attribution | Pass | Staging and live. Chrome decoded 30 main and 42 stage photos per site. All 72 file hashes, plant and stage associations, captions, creators, licences and source destinations matched the approved records. The five staging replacements also passed both URL button checks. |
| External source access | Blocked | 82 of 83 distinct recorded source and licence URLs responded successfully after retries. The [PLANT-029 Young publisher link](https://www.mdpi.com/2223-7747/12/5/1155#fig_body_display_plants-12-01155-f004) returned HTTP 403 here. [Figure 4 in the archived paper](https://pmc.ncbi.nlm.nih.gov/articles/PMC10005155/pdf/#page=7) provides a cross-check. The approved credit stays intact. |
| Two iPhone displays | Pass | Live Telegram recording, 21 December. Hoya Young at 0:29 and Friendship Plant Young at 0:56 showed the general photo, pending notice, creator, licence and Original photo buttons. |
| Remaining iPhone gallery | Blocked | No iPhone footage of Arabian Jasmine Young, Lantana Young or Scorpion Orchid Growing. Link opening on the iPhone remains unverified for all five. |
| Independent plans | Pass | Hosted staging. Two PLANT-001 entries started with 12 copied tasks each. Added, edited and removed tasks on one. The other entry and the full catalogue snapshot including care templates and photos stayed identical. |
| History and reminders | Pass | Staging API and reopened Chrome. [Care history](docs/audit/2026-12-23/reopen-history.png) showed one dry observation and one watering. The [three-day check](docs/audit/2026-12-23/reopen-reminders.png) was due 26 December after the 23 December observation. |
| Journal ownership | Pass | Staging private Storage and API. Replaying the upload returned the same photo ID. A fresh owner session returned the exact PNG bytes and [displayed the test image](docs/audit/2026-12-23/reopen-photos.png). The public URL and wrong entry were denied. |
| System photo picker | Pass | Two Flutter regression cases reproduced the lost draft when the webview was hidden. With the fix, selections before and after resume survive a successful server recheck. A revoked session discards the draft. Invalid replacements clear old selections. |
| Browser upload from the form | Pass | Staging build [`baa53b6`](https://github.com/Panhamad1/Capstone-Year3-DamPka/commit/baa53b69686cf7d4165850e07c7ebd1c4fab0c3d). Chrome and WebKit tested cancel, bad input and choosing a PNG across simulated hide and resume. Both uploaded, reopened under a new owner session and deleted it through the form. |
| Journal after app switches | Pass | Local release in Chrome and WebKit with isolated sessions on the staging database. A chosen preview survived a switch and required an explicit upload. Reopening a saved photo required a new server read. After a second owner session deleted it, the first session got 404 and returned to an empty journal. Both runs removed their test accounts and files. Flutter tests covered caption retention and a revoked session discarding the entire editor. |
| iPhone photo picker | Pass | Owner-reported after the picker fix. This confirms the reported interaction. There was no matching staging upload receipt to independently confirm persistence. |
| Short-screen preview | Pass | On 29 December, the local release bundle from `9cea395` used the hosted staging API. [Chrome](docs/audit/2026-12-29/chrome-preview.png) and [WebKit](docs/audit/2026-12-29/webkit-preview.png) at 390 × 635 showed the selected photo and Upload photo button above the badge. Upload, reopen, isolation, delete and test cleanup passed again. |
| Deletion and cleanup | Pass | Staging. A repeated delete was safe. Owner read immediately returned 404 and listing was empty. The object initially remained private behind a delayed queue entry. The existing staging job cleared the entry and the object became unavailable in Storage. Later test runs removed only their own files. Final queue and disposable account counts were zero. Production cleanup was verified in the subsequent 30 December release. |
| Tutorial button | Pass | Telegram Desktop. Tapping the Khmer tutorial button opened DamPka Official. No message was sent. |
| Tutorial content | Fail | The only visible group item was its creation notice. The owner needs to publish a reviewed walkthrough for the destination to teach users. |
| English and Khmer | Pass | All 525 interface keys have Khmer text. Tested Info, navigation, the tutorial, scrolling and switching back in Telegram Desktop. Chrome at 320 × 568 rendered [Khmer Info](docs/audit/2026-12-23/km-info.png) and the [sync dialog](docs/audit/2026-12-23/km-status.png). Missing reviewed plant translations fall back to English. |
| Staging badge clearance | Pass | Telegram Desktop and Chrome. At 320 × 568 the Info button ended at y=473 and the badge frame began at y=504. At 390 × 780 the two edges were 685 and 716. Info was tappable. |
| Search and Add placement | Pass | Staging Chrome. At 320 × 344, scrolling brought the [full Search button](docs/audit/2026-12-23/short-search.png) above the badge. A tap returned Pothos. At 320 × 568, [Add to My Garden](docs/audit/2026-12-23/small-add.png) ended 18 px above the badge and a signed-out tap opened the Telegram sign-in screen. |
| Old Netlify live badge clearance | Fail | [Live Chrome](docs/audit/2026-12-23/dampka-layout.png), 390 × 780, and the 21 December iPhone video. Overlap appeared on Reminders and Info at 0:05, Add to My Garden at 0:29 and Search with the keyboard open at 0:47. The video cannot establish tap behavior. The current GitHub Pages app has no Netlify badge. |
| iPhone language switch | Pass | The owner confirmed on iPhone that selecting ខ្មែរ changed the interface to Khmer. |
| iPhone layout and Khmer review | Blocked | The staged badge fix still needs a physical keyboard-open and keyboard-closed check. Fluent review of the phrasing is pending. No new plant translations or rights were inferred. |
| Interrupted save and retry | Pass | Hosted staging. Discarded the successful save response body and retried the same operation ID. The reopened history had exactly one observation. Repeating the upload also produced one photo. |
| Offline behavior | Pass | Chrome, staging. Disconnected Pothos search showed [Retry](docs/audit/2026-12-23/offline.png). Reconnecting and retrying [restored the result](docs/audit/2026-12-23/reconnected.png). A fresh offline launch returned `ERR_INTERNET_DISCONNECTED`. Internet is required. There is no background sync. |
| Local quality checks | Pass | Clean Windows checkout. Flutter analysis found no issues. 358 Flutter tests, 85 Node backend tests, four Chrome adapter tests and one Deno runtime test passed. Both Edge entry points type-checked. |
| Release packages | Pass | Clean checkout. Staging and production-candidate release builds and their Netlify package checks passed. The production package was subsequently published to GitHub Pages. |
| Publish handoff changes to staging | Blocked | Netlify returned HTTP 403 for exhausted credits on 23 and 29 December. These changes are on GitHub Pages. The previous Netlify builds are unchanged. The account lists 2 January 2027 at 15:00 Cambodia time as its next usage period. Recheck available credits before staging deployment. |
| GitHub CI | Pass | GitHub reported successful Flutter checks for the current heads of [PRs #6–#11](https://github.com/Panhamad1/Capstone-Year3-DamPka/pulls). These checks apply to those PRs only. |
| Earlier handoff CI | Blocked | The initial handoff had no PR run. PRs #6–#11 were subsequently closed without merging. Check [GitHub Actions](https://github.com/Panhamad1/Capstone-Year3-DamPka/actions) for current integration results. |

## What remains before the team signs off

1. **Rehearse on the devices you will present with.** Reopen the named Mini App in Telegram, confirm the saved garden and photo on both devices, then test the keyboard, scrolling, app switching and Khmer labels. Hide notifications and private content. Keep a short redacted screen recording available if venue Wi-Fi fails.
2. **Use the final 36-slide deck.** Slide 3 correctly maps all nine sections. Slide 17 matches the live Mint profile with nine care items and four stages. Prepare a real contribution, a file you changed and a test result for the panel. Apply the updates below or say them aloud.
3. **Collect evidence.** Use a copy of the [acceptance sheet](docs/audit/current/acceptance.csv) per tester and record device, release, observed outcome, decision and redacted evidence. Ask a fluent reader to check the [Khmer wording](docs/audit/current/khmer-review.csv). Keep personal evidence out of Git.
4. **Check Info → Tutorial.** The last inspection found only the group creation notice. Confirm that a walkthrough is available before demonstrating it. The group owner can use the practice steps above as a draft.
5. **Disclose remaining coverage gaps.** The 55 general references still need independently reviewed stage images. The PLANT-029 Young publisher returned HTTP 403 again on 30 December. See the archived figure in the earlier audit. Keep the original credit and avoid relying on that external page during the demo.

### Release corrections for the final deck

| Slides | Presenter wording |
| --- | --- |
| 18 | Earlier owner feedback confirmed device sync. For this release we tested independent sessions with the same account and verified that a different account could not read the image. |
| 19 and 30 | The release passed 367 Flutter tests, 93 backend tests, five Chrome adapter tests and one Deno runtime test. The nickname test still passes at the 100-code-point boundary. Use the release run instead of adding older counts. |
| 20 | A new launch requires internet. During a connection loss, a previously opened public profile can still be read in the same session. Reconnect and retry to save. |
| 22 and 23 | Photo cleanup is enabled twice an hour. A manual workflow run removed the queued test file and preserved the active file. Monitor the scheduled runs. Of 107 stage views, 55 still need exact photos. The original five were examples. |
| 29 and 36 | The live app was built from master `6cd8c48`, checked by [run 52586216866](https://github.com/Panhamad1/Capstone-Year3-DamPka/actions/runs/52586216866) and published as `gh-pages` commit `81f70c5`. |

## Phone checklist

The owner confirmed photo sync on the previous release. Remaining iPhone checks cover Khmer wording, the tutorial, scrolling, returning from another app and tab placement with the keyboard open and closed.

For each entry below, open the stage in Telegram. Look for **General plant photo** and the notice that a photo for that growth stage is pending. Check the creator, open the licence and **Original photo**, and return to the app. These are general references while the five exact stage images await review and reuse approval.

| Plant | Stage | Creator | Licence | Chrome, staging and live |
| --- | --- | --- | --- | --- |
| PLANT-013 Wax Plant / Hoya | Young | Wo st 01 | CC BY-SA 3.0 DE | Pass |
| PLANT-015 Friendship Plant | Young | Mokkie | CC BY-SA 3.0 | Pass |
| PLANT-020 Arabian Jasmine | Young | Sathiyaraj Durai | CC0 | Pass |
| PLANT-024 Scorpion Orchid / Mokara Orchid | Growing | KimonBerlin | CC BY-SA 2.0 | Pass |
| PLANT-027 Lantana | Young | Kibet254 | CC BY-SA 4.0 | Pass |

Keep the original source records and their restrictions. PLANT-012 Young has a noncommercial licence. PLANT-017 Young is public domain without a separate licence page. For PLANT-024 Young, the article shows the image on page 4 and the CC BY statement on page 1. The statement gives no version.

## Pull and run locally

Use Flutter **3.47.6** and Chrome. For a first checkout, run

```sh
git clone --branch master https://github.com/Panhamad1/Capstone-Year3-DamPka.git
cd Capstone-Year3-DamPka
```

For an existing checkout, save your local work first and run

```sh
git fetch origin
git switch master
git pull --ff-only
git log -1 --format=%H -- explaination.md
```

To explore locally without credentials, run

```sh
flutter pub get --enforce-lockfile
flutter run -d chrome -t tool/library_preview.dart
```

Pick **Reply: design examples** for temporary examples. For changes, branch from develop with `git switch -c feature/your-task origin/develop`. Run `flutter analyze` and `flutter test` before sharing. Never include bot tokens, service keys, database credentials or Telegram launch data in Git, screenshots or chat.
