# Private journal limits

The additive production migration, capstone API v5 and web release went live on 30 December 2026. See the [release checks](../../explaination.md#live-release-and-evidence). No plant recognition or content classification is used. Only upload photos you have permission to use.

## What counts

- A garden entry can have 10 photos. An account can have 50 photos and 25 MiB (26,214,400 bytes) across all entries, including inactive entries. Pending and ready items count. Deletion releases the logical allowance immediately.
- The database allows five new reservations per rolling minute and twenty per rolling 24 hours per account. Matching operation retries reuse the original receipt. Deleting a photo or plant does not reset the rate window. Historical receipts have no reservation time, so the windows begin when this change is applied.
- Before upload, the web picker keeps small files unchanged. It resizes and JPEG-encodes larger files locally, targeting at most 500,000 bytes. Transparent areas become white during conversion. The preview shows the version that will be uploaded.
- The server retains the 5 MiB, 16-megapixel JPEG/PNG input limits for compatibility. It calculates quota from actual uploaded bytes. Client compression is an optimization. Existing files are never rewritten. Accounts over a limit can still list, open or delete photos.
- Limits cover new reservations, not every inbound HTTP request or download. They do not replace project-wide bandwidth limits, request throttling or usage alerts.

## Existing databases

Run `node tool/prepare-production-migration.mjs` locally to generate reviewable SQL under `build/capstone-production-migration/`. This writes files only. Never replay the fresh installation script against a populated journal.

For a future authorized rollout, use only the matching additive script on an existing site. Staging uses `photo-limits-staging.sql` with `garden_photos`. Production uses `photo-limits.sql` with `garden_private_photos`. Both retain the original function signatures, rows, object paths, receipts and grants. Apply the database change before the matching API and client. Old clients can receive a generic refusal until updated.

The usage display is based on a fresh journal list. Reopen or pull to refresh after changes on another device. The server checks the current allowance on each new upload even when the screen is stale.

## Cleanup and verification

The existing protected cleanup handler processes up to 20 queued paths per run. It excludes ready and pending rows, expires unfinished reservations older than 24 hours and waits for the queue delay before removing files. Physical storage can temporarily exceed the logical allowance. Failed jobs remain queued. A scheduler must call the handler for this work to advance. The [production workflow](../../.github/workflows/photo-cleanup.yml) is enabled on master twice per hour. A [manual run](https://github.com/Panhamad1/Capstone-Year3-DamPka/actions/runs/52621651523) succeeded and the queue was independently verified empty. Monitor scheduled runs and backlog separately. Set DAMPKA_CLEANUP_ENABLED to false to pause the caller.

Test locally with `flutter test test/private_photo_journal_test.dart`, `dart test --platform chrome test/garden_photo_picker_web_test.dart` and `node --experimental-strip-types --test supabase/tests/garden_photos_staging.test.mjs supabase/tests/production_candidate.test.mjs` after installing the repository test dependencies. The database tests use isolated synthetic data and simulated file storage.
