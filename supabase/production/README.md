# DamPka Capstone I production runbook

The production database and Capstone app are live. Supabase serves the `capstone` function, and Netlify serves the Flutter web build from a manual deployment. The first database rollout used placeholders. Public catalogue files and credits were published in a subsequent rollout. See the [team handoff](../../explaination.md) for the app and current verification status.

## Build and verify locally

```sh
node tool/prepare-production-migration.mjs
flutter build web --release --no-pub --dart-define=CAPSTONE_PRODUCTION_CANDIDATE=true --output=build/capstone-production-web
node tool/prepare-netlify-staging.mjs --production-candidate
node --experimental-strip-types --test tool/check-netlify-production.mjs
```

The generated [migration](../../build/capstone-production-migration/capstone.sql) applies as one transaction to the existing Telegram/session and garden baseline. It adds the full garden routines and a separate journal table without replacing existing sessions, garden entries, or the legacy photo table. Its catalogue constraint rejects synthetic IDs A through D. The package includes no catalogue import, workbook data, user records, or credentials. Production profiles require `VERIFIED` review. The staging approval for workbook prototype rows cannot be reused for production publication.

Before rollout, the read-only check confirmed the expected session routines and permissions, no fixture IDs or legacy care/photo metadata, zero published `VERIFIED` plants, and no production bucket. The migration also passed on a disposable reconstruction of the production schema. Do not rerun the first-rollout SQL on the current production database.

## Catalogue workbook review and rehearsal

The production workbook payload is separate from the schema migration. It updates the 30 existing plants, 347 existing templates, and 120 existing stage mappings in place. The read-only comparison confirmed those care keys and stage applicability values match the live baseline. Profile details include 86 problem entries and 146 source references. Workbook caveats are retained. The import does not link or approve any of the catalogue photo candidates, and private journal photos are owned by their garden accounts.

The current Google Sheets export was compared with the ten data tabs used by the workbook bundle. Values matched after normalizing dates and spreadsheet numeric formatting. Re-export and repeat the comparison for any newer workbook before relying on this bundle.

```sh
node --experimental-strip-types tool/prepare-production-catalogue.mjs build/staging-catalogue-import.json
node --experimental-strip-types tool/check-production-catalogue.mjs build/staging-catalogue-import.json build/production-schema-metadata.json
```

Review `build/capstone-production-catalogue/review-payload.json` and `review-summary.json`. The SQL in `import-after-approval.sql` requires the exact payload SHA-256 in the database session setting `dampka.approved_catalogue_sha256` and refuses an unexpected or already published baseline. Set it only for the separately approved production import. The local rehearsal sets it only in disposable PostgreSQL and verifies rollback on mismatch, the signed-in garden and copied care, and private uploads and cleanup with simulated Storage. No live bucket is needed for this rehearsal.

### Approved workbook and release bundle

The [catalogue approval record](catalogue-approval.json) binds the project owner's production approval to the exact workbook payload and the placeholder image policy. A changed payload requires a new content review.

```sh
node --experimental-strip-types tool/prepare-production-release.mjs build/staging-catalogue-import.json
```

The release builder writes the manifest, approved catalogue payload, private bucket specification, and one database transaction to `build/capstone-production-release/`. The combined SQL applies the schema and catalogue in order and rolls both back on failure. It checks that the private bucket already matches the specification and that no catalogue photo is approved for publication.

The project owner separately authorized the database rollout. The combined transaction created the bucket, applied the schema, and imported the approved catalogue. The local [verification receipt](../../build/capstone-production-release/production-database-receipt.json) records post-commit counts, privacy checks, and placeholder results. The `dampka_catalogue_reader` login is now enabled. The [reader receipt](../../build/capstone-production-release/production-reader-receipt.json) records the real connection, enforced row-level security, 30 profiles over two pages, placeholder results, and the private-table denial checks. An app rollback should preserve the database and private Storage data for review. Catalogue images can be approved separately when their plant matches, permissions, and credits are confirmed.

## Private Storage and release configuration

- The live `dampka-private-garden` bucket matches the [bucket settings](private-bucket.json). The production smoke test verified an owner could upload, read and delete a test photo, while a second account, signed-out requests, and the public object URL were denied. The test file and both synthetic accounts were removed. [Live privacy receipt](../../build/capstone-production-release/live-private-smoke-receipt.json)
- Production uses Netlify for the static Flutter files and Supabase for the `capstone` Edge Function. Prepare `build/netlify-production-supabase` for an explicitly authorized web deployment. The Git-linked default build still produces the original sign-in app.
- The live `capstone` function uses `TELEGRAM_BOT_TOKEN`, `PLANT_LIBRARY_DATABASE_URL`, `DAMPKA_PHOTO_CLEANUP_TOKEN` and Supabase's server-injected service credential. The cleanup token is also stored in Vault as `dampka_photo_cleanup_token`. Keep all values in server-side secret storage. The local operator can consult the Git-ignored [Edge secret receipt](../../build/capstone-production-release/supabase-edge-secret-receipt.json). [Supabase Edge Function secrets](https://supabase.com/docs/guides/functions/secrets)
- Automatic photo cleanup is enabled through [GitHub Actions](../../.github/workflows/photo-cleanup.yml). See the [limits and cleanup notes](photo-limits.md). File access ends at deletion. An authorized operator can send an HTTPS `POST` to the live function's `/capstone/photo-cleanup` endpoint with the server-side cleanup token in the `x-dampka-cleanup-token` header. The verified endpoint returns HTTP 204 after a successful batch and retains failed jobs for retry. Use a trusted caller that injects the token at runtime and keeps headers out of logs. The retired `pg_net` schedule put the token into a database queue visible to other database roles. [Supabase request queue access](https://supabase.com/kb/troubleshooting/database-roles-can-read-request-headers-queued-by-pg_net-ad6357)
- The live Library reads credited primary and stage photos from the public `dampka-catalogue-images` bucket. It shows a placeholder when a file is unavailable. Five stage slots display a labelled general reference with its credit while the matching stage photo is pending. Garden photos use the separate private bucket.
- Rollback starts by disabling the new gateway and returning to the previous app version. Preserve new garden data and Storage objects. Prepare and review any reverse schema changes after checking for new records and outside dependencies. Never point the production gateway at the staging database or bucket.
