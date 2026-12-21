# DamPka Capstone I handoff

DamPka is a Flutter web app that opens inside Telegram. Capstone I has one deliverable, the Telegram Mini App. A standalone phone app and the AI plant scanner are outside this release.

- [Open the live Mini App in Telegram](https://t.me/dampka_bot/DamPka)
- [Open the staging Mini App in Telegram](https://t.me/dampka_bot/DamPkaStaging)
- [Source branch for testing](https://github.com/Panhamad1/Capstone-Year3-DamPka/tree/feature/capstone-i-handoff)

## What works today

| Area | What you can do |
| --- | --- |
| Library | Browse all 30 approved plant profiles. Search, filter, and open profiles with care, safety, plant problems, sources and credited photos. PLANT-026 is Blue Daze (*Evolvulus glomeratus*). |
| My Garden | Sign in by opening DamPka in Telegram. Add a plant, update its entry, and manage a private copy of its care plan. Editing one entry leaves the original Library plan and other garden entries intact. |
| Care and reminders | Add, edit or remove tasks. Record observations and watering separately. View history and in-app reminders calculated from saved task dates when the app opens or refreshes. |
| Private photo journal | Upload, view and delete photos under a garden entry. Supabase keeps journal photos in a private bucket. Library photos are in a separate public bucket. |
| Info and language | Open the app tutorial from Info, switch between English and Khmer, and access account actions. Missing reviewed Khmer catalogue text falls back to English. |

Netlify serves the Flutter web files. Supabase handles the catalogue, Telegram verification, private garden records and Storage. The live Capstone build was published manually. The source branch gives the team the code for review and local testing.

## What we verified

- Mobile-sized Chrome loaded all 30 main plant photos and 42 growth-stage photos. All five general-photo replacements showed the image, credit, licence and source controls.
- The iPhone recording shows the live Library inside Telegram, with the Hoya and Friendship Plant general photos and their credits visible. The project owner reported that the other plants they checked also displayed correctly. The recording does not cover all five entries.
- The project owner confirmed that My Garden opens inside Telegram on their iPhone. A separate live smoke test verified that an owner could upload, read and delete a test photo. Signed-out and second-account reads were denied. The test records and photo were removed.
- A staging Chrome check verified independent care-plan edits, separate observation and watering records, and reminder updates. It also verified that a disconnected private session stays locked and a failed write requires manual retry after reconnecting.
- The handoff branch fills in the remaining Khmer interface messages and opens tutorials through the Telegram Mini App link API, with a browser fallback. A 320-pixel Chrome test exercised Khmer Info, the sync dialog and the tutorial button with a simulated Telegram SDK. Review the wording and try the button from a phone after the branch is published to staging.
- The branch passed Flutter analysis, 345 Flutter tests, 85 backend tests, four Chrome adapter tests, and the local staging web build and package check.

## Pull and run locally

Install Flutter **3.47.6** and Chrome. If you are cloning for the first time, run:

```sh
git clone --branch feature/capstone-i-handoff https://github.com/Panhamad1/Capstone-Year3-DamPka.git
cd Capstone-Year3-DamPka
```

If you already cloned it, run these from the project folder:

```sh
git fetch origin
git switch feature/capstone-i-handoff
git pull --ff-only
```

Then run:

```sh
flutter pub get --enforce-lockfile
flutter run -d chrome -t tool/library_preview.dart
```

In the preview, pick **Reply: design examples** to try the Library and sample garden flows. The preview uses temporary example data and needs no credentials. Use the staging Telegram link for real sign-in and write tests. Keep bot tokens, database passwords and service keys out of Git and chat.

## What the team can test next

1. On a phone, use the staging link to add two entries for the same plant. Edit one care plan and confirm the second entry stays unchanged. Record an observation and watering, then check reminders.
2. Reopen staging with the same Telegram account on another device. Check that its garden and photo journal still appear. With a second account, confirm those entries stay private.
3. On the branch's next staging build, check the Khmer wording and layout on a small phone. Open the tutorial from Info and check that Telegram shows the tutorial group. Capture the phone model, Telegram version, steps, expected result and actual result for any issue.
4. Finish the iPhone photo-credit sweep with the table below. Check the **General plant photo** label, photographer, licence and original-source link.

| Plant | Stage with a general photo | Credit | Licence |
| --- | --- | --- | --- |
| Wax Plant / Hoya | Young | Wo st 01 | CC BY-SA 3.0 DE |
| Friendship Plant | Young | Mokkie | CC BY-SA 3.0 |
| Arabian Jasmine | Young | Sathiyaraj Durai | CC0 |
| Scorpion Orchid / Mokara Orchid | Growing | KimonBerlin | CC BY-SA 2.0 |
| Lantana | Young | Kibet254 | CC BY-SA 4.0 |

These five images show the correct plant as a general reference. The app labels the specific growth-stage photo as pending. Use the current labels until suitable stage photos with reuse rights are approved.

## Known limits and contribution workflow

- Offline browsing and automatic sync are unavailable. If a save fails, reconnect and retry in the app.
- Reminders are in-app only. Khmer interface wording still needs team review.
- Deleted journal photos become inaccessible immediately. Automatic background removal of queued storage objects is pending.
- The iPhone recording shows a Netlify badge near the bottom actions. Check whether it covers a tab or button and include a screenshot with any report. [Netlify badge settings](https://docs.netlify.com/manage/projects/powered-by-netlify-badge/)
- Make changes on your own branch from this handoff, for example `git switch -c feature/your-task`. Run `flutter analyze` and `flutter test` before sharing the branch. Coordinate the review base with the lead while the handoff is ahead of `develop`. Keep releases and production settings under the lead's control.
