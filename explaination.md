# DamPka | ដាំផ្កា • Capstone I handoff

**Demo verdict on 23 December 2026 (Cambodia)** — Ready for a guided, online demo in Telegram Desktop using the approved staging account. The iPhone and physical two-device checks are still open. Show the tutorial link only. Its destination has no visible tutorial post yet.

[Open DamPkaStaging in Telegram](https://t.me/dampka_bot/DamPkaStaging?startapp=dampka_stage) · [Public staging Library](https://dampka-staging.netlify.app/) · [Live Mini App](https://t.me/dampka_bot/DamPka) · [Handoff branch](https://github.com/Panhamad1/Capstone-Year3-DamPka/tree/feature/capstone-i-handoff)

This release is a Flutter web Mini App. The AI scanner and standalone iOS and Android apps are outside Capstone I. Use staging for every write. The browser link alone gives access to the public Library. Private features require a verified Telegram session and staging access.

## What the team can show

1. Open the staging link **inside Telegram**. Confirm the yellow **DamPkaStaging** banner. Select **Library**, search for Pothos, open it and choose **Add to My Garden**. Give the entry a nickname and save it.
2. Open **My Garden** and select the entry. Use **Edit care plan**, change a task and tap **Save care plan**. Each garden entry has its own copy.
3. Use **Record check** for observations. Use **Record watering** only when watering happened. Set a personal reminder interval and reopen **Reminders** to see the next check. Reminders appear in the app when opened or refreshed. There are no push notifications.
4. Open **Private photos → Add photo**. Use a non-personal test picture. Reopen the entry to confirm the picture was saved. Delete your test photo and test plant afterward.
5. Try **Info → Language preferences → ខ្មែរ**. Return to English the same way. The tutorial button opens **DamPka Official**. This walkthrough is a draft the group owner can review before posting.

## Revision and environments

- Final application commit [`57a95e3`](https://github.com/Panhamad1/Capstone-Year3-DamPka/commit/57a95e32ac4d8f63ce823dbbda791cdd7cb99fed). The full suite also passed at audit commit [`46debff40c46bad8c9bbc44af96901e0c736ca16`](https://github.com/Panhamad1/Capstone-Year3-DamPka/commit/46debff40c46bad8c9bbc44af96901e0c736ca16). This phone evidence update changes documentation only. Run `git log -1 --format=%H -- explaination.md` after pulling for the [final handoff commit](https://github.com/Panhamad1/Capstone-Year3-DamPka/commits/feature/capstone-i-handoff/explaination.md).
- Netlify staging deploy `6b2abc1d2c5bc06d9385e1c5` served `main.dart.js` with SHA-256 prefix `d2a21ac5b4d0`. The live bundle retained prefix `60a6df7d38c0`. Production was read-only. No changes to BotFather, production settings, `master` or `develop`.
- The old staging Library included synthetic examples, lacked the approved gallery and had the old identity for PLANT-026. The staging database now has the reviewed Blue Daze correction and a separate public gallery. The hosted Library excludes fixtures before counting and paging. The private journal bucket stays private.
- The handoff adds a localized staging banner, clears the bottom navigation above the Netlify badge and links the orchid article's licence statement. The live deployment predates these changes.

## Audit results

**Pass** means the stated environment was tested. **Fail** describes an observed shortfall. **Blocked** identifies missing access or evidence. Chrome dimensions describe browser viewports. The private browser tests used synthetic sessions with the hosted staging API. The Telegram Desktop launch used a real signed-in account.

| Check | Result | Environment and evidence |
| --- | --- | --- |
| Telegram launch and My Garden | Pass | Windows Telegram Desktop, Saved Messages → DamPka Staging. The webview opened `dampka-staging.netlify.app` with the staging parameter. My Garden finished loading and showed “Your garden is empty”. |
| Session privacy | Pass | Hosted staging API. Anonymous, expired and logged-out sessions returned 401 for garden and photo reads. A different test user saw an empty garden, got 404 for the owner's plan and photo, and could not save plan changes. |
| Same account after reopening | Pass | Separate Chrome contexts and fresh staging sessions. The owner saw two entries and recovered the photo. The second test account saw an empty garden. |
| Same account on two physical devices | Blocked | The laptop session worked. The staging iPhone entry and photo were unavailable for comparison. A second Chrome context cannot prove device sync. |
| Approved Library | Pass | Staging and live public APIs. 20 + 10 unique profiles, no further page, 30 distinct IDs. Pothos and Blue Daze each returned one result. Indoor (on table) returned 5, Easy 17, both 3, a missing name 0. PLANT-026 is Blue Daze (*Evolvulus glomeratus*). |
| Images and attribution | Pass | Staging and live. Chrome decoded 30 main and 42 stage photos per site. All 72 file hashes, plant and stage associations, captions, creators, licences and source destinations matched the approved records. The five staging replacements also passed both URL button checks. |
| External source access | Blocked | 82 of 83 distinct recorded source and licence URLs responded successfully after retries. The [PLANT-029 Young publisher link](https://www.mdpi.com/2223-7747/12/5/1155#fig_body_display_plants-12-01155-f004) returned HTTP 403 here. [Figure 4 in the archived paper](https://pmc.ncbi.nlm.nih.gov/articles/PMC10005155/pdf/#page=7) provides a cross-check. The approved credit stays intact. |
| Two iPhone displays | Pass | Live Telegram recording, 21 December. Hoya Young at 0:29 and Friendship Plant Young at 0:56 showed the general photo, pending notice, creator, licence and Original photo buttons. |
| Remaining iPhone gallery | Blocked | No iPhone footage of Arabian Jasmine Young, Lantana Young or Scorpion Orchid Growing. Link opening on the iPhone remains unverified for all five. |
| Independent plans | Pass | Hosted staging. Two PLANT-001 entries started with 12 copied tasks each. Added, edited and removed tasks on one. The other entry and the full catalogue snapshot including care templates and photos stayed identical. |
| History and reminders | Pass | Staging API and reopened Chrome. [Care history](docs/audit/2026-12-23/reopen-history.png) showed one dry observation and one watering. The [three-day check](docs/audit/2026-12-23/reopen-reminders.png) was due 26 December after the 23 December observation. |
| Journal ownership | Pass | Staging private Storage and API. Replaying the upload returned the same photo ID. A fresh owner session returned the exact PNG bytes and [displayed the test image](docs/audit/2026-12-23/reopen-photos.png). The public URL and wrong entry were denied. |
| Deletion and cleanup | Pass | Staging. A repeated delete was safe. Owner read immediately returned 404 and listing was empty. The object initially remained private behind a delayed queue entry. The existing staging job cleared the entry and the object became unavailable in Storage. Later test runs removed only their own files. Final queue and disposable account counts were zero. Production cleanup remains unverified and unchanged. |
| Tutorial button | Pass | Telegram Desktop. Tapping the Khmer tutorial button opened DamPka Official. No message was sent. |
| Tutorial content | Fail | The only visible group item was its creation notice. The owner needs to publish a reviewed walkthrough for the destination to teach users. |
| English and Khmer | Pass | All 526 interface keys have Khmer text. Tested Info, navigation, the tutorial, scrolling and switching back in Telegram Desktop. Chrome at 320 × 568 rendered [Khmer Info](docs/audit/2026-12-23/km-info.png) and the [sync dialog](docs/audit/2026-12-23/km-status.png). Missing reviewed plant translations fall back to English. |
| Staging badge clearance | Pass | Telegram Desktop and Chrome. At 320 × 568 the Info button ended at y=473 and the badge frame began at y=504. At 390 × 780 the two edges were 685 and 716. Info was tappable. |
| Search and Add placement | Pass | Staging Chrome. At 320 × 344, scrolling brought the [full Search button](docs/audit/2026-12-23/short-search.png) above the badge. A tap returned Pothos. At 320 × 568, [Add to My Garden](docs/audit/2026-12-23/small-add.png) ended 18 px above the badge and a signed-out tap opened the Telegram sign-in screen. |
| Live badge clearance | Fail | [Live Chrome](docs/audit/2026-12-23/dampka-layout.png), 390 × 780, and the 21 December iPhone video. Overlap appeared on Reminders and Info at 0:05, Add to My Garden at 0:29 and Search with the keyboard open at 0:47. The video cannot establish tap behavior. The fix is deployed on staging only. |
| iPhone language switch | Pass | The owner confirmed on iPhone that selecting ខ្មែរ changed the interface to Khmer. |
| iPhone layout and Khmer review | Blocked | The staged badge fix still needs a physical keyboard-open and keyboard-closed check. Fluent review of the phrasing is pending. No new plant translations or rights were inferred. |
| Interrupted save and retry | Pass | Hosted staging. Discarded the successful save response body and retried the same operation ID. The reopened history had exactly one observation. Repeating the upload also produced one photo. |
| Offline behavior | Pass | Chrome, staging. Disconnected Pothos search showed [Retry](docs/audit/2026-12-23/offline.png). Reconnecting and retrying [restored the result](docs/audit/2026-12-23/reconnected.png). A fresh offline launch returned `ERR_INTERNET_DISCONNECTED`. Internet is required. There is no background sync. |
| Local quality checks | Pass | Clean Windows checkout. Flutter analysis found no issues. 346 Flutter tests, 85 Node backend tests, four Chrome adapter tests and one Deno runtime test passed. Both Edge entry points type-checked. |
| Release packages | Pass | Clean checkout. Staging and production-candidate release builds and their Netlify package checks passed. The production package was built locally only. |
| GitHub CI | Pass | GitHub reported successful Flutter checks for the current heads of [PRs #6–#11](https://github.com/Panhamad1/Capstone-Year3-DamPka/pulls). These checks apply to those PRs only. |
| Handoff CI and approval | Blocked | No handoff PR or branch CI run. [Flutter CI](.github/workflows) runs on pushes and PRs targeting `develop` or `master`. `develop` requires Flutter checks and one approving teammate. No approving reviews were present on #6–#11. #11 remains a draft. |

## Phone checklist

On the iPhone, open staging inside Telegram with the same account as the laptop. Save Pothos as **Phone QA**, upload a non-personal picture and leave both until the laptop confirms the entry and photo. Then remove both from staging. Check Khmer text, the tutorial, scrolling and all four tabs with the keyboard open and closed.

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
git clone --branch feature/capstone-i-handoff https://github.com/Panhamad1/Capstone-Year3-DamPka.git
cd Capstone-Year3-DamPka
```

For an existing checkout, save your local work first and run

```sh
git fetch origin
git switch feature/capstone-i-handoff
git pull --ff-only
git log -1 --format=%H -- explaination.md
```

To explore locally without credentials, run

```sh
flutter pub get --enforce-lockfile
flutter run -d chrome -t tool/library_preview.dart
```

Pick **Reply: design examples** for temporary examples. For changes, branch from the handoff with `git switch -c feature/your-task`. Run `flutter analyze` and `flutter test` before sharing. Never include bot tokens, service keys, database credentials or Telegram launch data in Git, screenshots or chat.
