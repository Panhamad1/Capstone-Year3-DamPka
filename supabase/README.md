# DamPka backend

## Separate Netlify staging project

This package is for a **new, separate Netlify project**. Its source is `tool/netlify-staging/`. The repo-root `netlify.toml` still belongs to the live app. The package does not require a tunnel or the existing bot's token.

Prepare the package locally from the repo root:

```powershell
flutter build web --release --no-pub --dart-define=CAPSTONE_STAGING=true --dart-define=CAPSTONE_STAGING_TELEGRAM_LINK=true --output=build/capstone-staging-web
node tool/prepare-netlify-staging.mjs
npm ci --prefix build/netlify-staging
node --test tool/check-netlify-staging.mjs
```

The resulting `build/netlify-staging/` is a standalone project directory. Its `web/` folder is the publish directory. The package serves sign-in, Library, and private garden API routes through Netlify Functions and private photo requests through an Edge Function. Photo requests use base64 and can exceed the buffered Node function payload limit. A separate scheduled function processes the existing staging photo cleanup queue after a staging publish. Validate photo upload and cleanup on the hosted staging runtime before declaring them ready there. [Function limits](https://docs.netlify.com/build/functions/configuration/) · [Scheduled functions](https://docs.netlify.com/build/functions/scheduled-functions/)

Once staging deployment is authorized, create and explicitly select a separate Netlify project. Use the standalone package root and its configuration, including the functions directories. A drag-and-drop upload of only the `web/` folder omits the API. Configure the following in the new project's server runtime settings, with Functions scope if available. The server refuses the existing live hostname, a mismatched project URL, and private requests without a session. [Netlify runtime variables](https://docs.netlify.com/build/functions/environment-variables/)

| Variable | Staging value |
| --- | --- |
| `STAGING_TELEGRAM_ORIGIN` | The new project's exact `https://…netlify.app` origin without a trailing slash. |
| `STAGING_TELEGRAM_BOT_ID` | Public numeric ID of `@dampka_bot`. |
| `STAGING_TELEGRAM_TEST_USER_IDS` | Comma-separated numeric Telegram account IDs allowed into staging. |
| `STAGING_READER_DATABASE_URL` | Existing restricted catalogue reader connection for the staging Supabase project. |
| `STAGING_SERVICE_ROLE_KEY` | Existing server-only service key for the staging Supabase project. |

After the approved staging deployment passes HTTPS and API checks, register **DamPkaStaging** through BotFather's `/newapp` on `@dampka_bot`, using the new Netlify URL. Use the separate launch link with `?startapp=dampka_stage`. No Netlify project has been created or linked by this preparation.

## Local Telegram staging rehearsal

Use the existing `@dampka_bot` with a separate direct-link Mini App. The proposed title is **DamPka Staging**, with short name `DamPkaStaging` and link `https://t.me/dampka_bot/DamPkaStaging?startapp=dampka_stage`. This link is prepared locally and has not been registered in Telegram. [Telegram direct-link Mini Apps](https://core.telegram.org/bots/webapps#direct-link-mini-apps)

Build the normal entry point. Add `--dart-define=CAPSTONE_STAGING_TELEGRAM_LINK=true` only after the separate link has been registered.

```powershell
flutter build web --release --no-pub --dart-define=CAPSTONE_STAGING=true --output=build/capstone-staging-web
```

Run from the repo root with the existing staging reader and service credentials. For genuine sign-in, add `--env-file=supabase/.env.staging.telegram.local` before the script path and set the following values in that ignored local file.

| Variable | Value |
| --- | --- |
| `STAGING_TELEGRAM_BOT_ID` | Numeric ID of `@dampka_bot`. If you already have the token, this is the portion before its colon. Copy only those digits. |
| `STAGING_TELEGRAM_TEST_USER_IDS` | Comma-separated numeric Telegram account IDs for approved testers. Usernames cannot be used here. |
| `STAGING_TELEGRAM_ORIGIN` | Exact approved HTTPS staging origin, without a path or trailing slash. Omit for a local Chrome rehearsal. |

The runner verifies Telegram signatures with Telegram's public key and checks the signed staging start marker, launch age, replay protection, and tester list. The marker distinguishes the intended launch flow and is public. The tester list controls staging access. The staging server does not need a bot token. [Telegram public-key verification](https://core.telegram.org/bots/webapps#validating-data-for-third-party-use)

```powershell
$driverEnv='PGHOST,PGPORT,PGUSERNAME,PGUSER,PGDATABASE,PGPASSWORD,PGSSLNEGOTIATION,PGMAX_PIPELINE,PGBACKOFF,PGKEEP_ALIVE,PGDEBUG,PGFETCH_TYPES,PGPUBLICATIONS,PGTARGET_SESSION_ATTRS,PGTARGETSESSIONATTRS,PGAPPNAME,USERNAME,USER,LOGNAME'
npx.cmd --yes deno@2.6.0 run --frozen --config=supabase/functions/plant-library/deno.json --env-file=supabase/.env.staging.reader.local --env-file=supabase/.env.staging.service.local "--allow-env=STAGING_TELEGRAM_ORIGIN,STAGING_TELEGRAM_BOT_ID,STAGING_TELEGRAM_TEST_USER_IDS,STAGING_READER_DATABASE_URL,STAGING_SERVICE_ROLE_KEY,$driverEnv" --allow-read=build/capstone-staging-web --allow-net=127.0.0.1:7357,ekdijwnjkgvyruvsneqz.supabase.co,aws-1-ap-southeast-2.pooler.supabase.com:6543 supabase/tools/serve_telegram_staging.ts
```

Open `http://127.0.0.1:7357/` in Chrome. The Library can use the staging database there. Signing in requires genuine signed Telegram launch data. This runner binds to loopback and serves the app, auth, catalogue, garden and photo endpoints on the same origin. It never uses the synthetic browser sign-in helper.

After separate approval for device access, serve the staging build and these routes together at a distinct HTTPS staging origin reachable by the phone. In BotFather, use `/newapp` for `@dampka_bot` with the staging title, short name, and HTTPS URL above. Open the new app through its direct link including `startapp=dampka_stage`. Keep the current Main Mini App, menu button and live URL as configured. [Telegram launch options](https://core.telegram.org/bots/webapps#implementing-mini-apps)

Current whole-app staging status, installed drafts, local entrypoints, source approval and verification limits: [Capstone I staging status](../docs/Capstone_I_Staging_Status.md). Older dated milestones below are historical; the user has since authorized larger staging-only batches. No production rollout or deployment is authorized.

Supabase Edge Functions and database security code for Telegram sessions and private garden reads.

## Layout

- `functions/telegram-auth/`: Telegram launch verification and session issuance.
- `functions/dampka-api/`: authenticated session operations and garden reads.
- `functions/plant-library/`: public catalogue handler, reader and local server connection.
- `functions/_shared/`: validation, cryptography, configuration and database access.
- `migrations/`: security migration for the existing application database.
- `tests/`: synthetic unit tests and separately controlled integration checks.

Configured project reference: `kugffyrzcegwykinenjs`. On 8 December 2026, DNS resolution and both function preflights passed, all eight negative live checks passed, and a fresh Telegram Desktop launch reached **Telegram session active**. Switching away and back showed verification followed by the active-session screen. Earlier DNS failure cleared without code or backend changes; its original cause is unknown. This verifies the observed desktop flow, not all devices or security scenarios. Source code and local configuration alone do not establish hosted state.

## Server configuration

Configure these secrets in the server environment only:

| Name | Purpose |
| --- | --- |
| `TELEGRAM_BOT_TOKEN` | Verify Telegram initData signatures |
| `APP_ALLOWED_ORIGINS` | Comma-separated HTTPS origins, including `https://dampka.netlify.app` |
| `SUPABASE_URL` | Project database API origin |
| `SUPABASE_SERVICE_ROLE_KEY` | Privileged database access from the functions |

The code supports the named `default` entry of `SUPABASE_SECRET_KEYS` when the legacy service-role key is absent. Never put privileged credentials in Flutter, public build configuration or version control.

Both functions declare `verify_jwt = false` in `config.toml` because they implement their own verification. This setting requires Telegram signature verification or opaque-session validation in the handler; it does not make private operations anonymous.

## Session flow

1. Flutter sends JSON with one `initData` field to `telegram-auth`.
2. The handler verifies HMAC, freshness, duplicate fields and Telegram identity.
3. The database rejects reused launches and limits session issuance.
4. The response contains `success`, `session_token`, `expires_at` and `user` with `user_id` and `display_name`.
5. Private requests send the opaque token as `Authorization: Bearer <token>`.

Tokens contain 256 random bits. The database stores SHA-256 hashes, with a seven-day absolute expiry. Flutter keeps credentials in memory. These tokens are not Supabase Auth JWTs.

Do not log launch data or tokens. If a sign-in response is lost, reopen the Mini App for fresh launch data rather than replaying the request. Server expiry and revocation enforce access; UI timers do not replace them.

## API contract

Base URL: `https://kugffyrzcegwykinenjs.supabase.co/functions/v1/`.

POST JSON to `dampka-api` with the opaque bearer token:

| Request body | Result |
| --- | --- |
| `{ "action": "session.status" }` | Verified user ID and session expiry |
| `{ "action": "session.logout" }` | Revoke the current session |
| `{ "action": "session.logout_all" }` | Revoke all sessions for the verified user |
| `{ "action": "gardens.list" }` | Up to 100 garden entries owned by the user |
| `{ "action": "gardens.get", "garden_entry_id": "<uuid>" }` | One owned garden entry |

Unexpected fields and client-supplied owner IDs are rejected. Invalid, expired or revoked sessions return 401. Absent entries and entries owned by another user return the same 404. The hosted private API supports the operations in the table above.

### Local staging garden save

`dampka-api` enables `gardens.create` only in `--staging-local` mode. The entry point binds to `127.0.0.1:8001`, pins the Supabase URL to staging project `ekdijwnjkgvyruvsneqz`, and uses only `STAGING_SERVICE_ROLE_KEY` from server configuration. The browser origin is limited to `http://127.0.0.1:7357`. A staging service key belongs only in an ignored server environment file.

Required JSON fields are `action: "gardens.create"`, `operation_id` (UUID), `plant_id`, and `start_date` (`YYYY-MM-DD`). Optional fields are `nickname`, `stage_id`, `check_days`, and `conditions`. Conditions may contain `climate_option`, `growing_place` (`Indoor`, `Balcony`, or `Outdoor`), `sunlight_option`, `pot_size`, `potting_mix`, or `rain_exposure`. The operation UUID stays the same on retry. A successful create or retry returns `200` with `{ "garden_entry_id": "<uuid>" }`. A changed payload for the same operation returns `409 operation_conflict`. Hidden or absent catalogue plants return `404 plant_not_found`, and a stage that does not apply returns `400 invalid_stage`.

The handler hashes the opaque bearer token, projects an allowlisted payload into `create_garden_entry`, and returns only the garden ID. The database derives ownership from the verified session and performs the save atomically. A local Deno test through the real staging Data API verified A–D saves, parallel retries, cross-user isolation, and session revocation. The staging test records were removed afterward. See the [garden staging review](drafts/garden_staging_review.md).

### Private staging care tracker

In local `--staging-local` mode only, `gardens.get` also returns `tasks`: saved garden item copies ordered by `sort_order`, then task UUID. The server verifies the session and owned entry before reading `garden_tasks` through the staging Data API and rechecks authorization before returning the snapshot. It returns only task ID, item type, description, reminder-enabled and completion flags; the service key stays on the server. Failed reads remain unavailable, never empty success. No schema or hosted function change is needed.

The staging `tool/library_preview.dart` My Garden cards open the saved tracker. An empty saved task array stays empty; no catalogue template or default check task is added. Private content and drafts are removed from view while inactive and the entry is reauthorized on resume. The existing mock editor remains separate. Run `flutter test test/private_care_tracker_test.dart` and `node --experimental-strip-types --test supabase/tests/staging_care_reader.test.mjs` for the read checks.

### Private staging plan editing

The local staging handler also accepts `gardens.plan.save`, with `operation_id` and `garden_entry_id` UUIDs, plus `expected_tasks` and `tasks` arrays. Each array item contains only `garden_task_id` and `description`; IDs must be unique within each array. `expected_tasks` is the complete previously read plan and `tasks` is the desired plan: omitted IDs remove only this entry's items, and new UUIDs add personal care tasks. An empty desired array explicitly removes every item. Descriptions must be nonblank and at most 2,000 Unicode code points. Shared HTTP body limits still apply. Changing item types, intervals, reminders or completion, and logging care remain separate milestones. Production mode rejects this action.

The staging-only SQL is [garden_plan_edit_staging.sql](drafts/garden_plan_edit_staging.sql). It was installed only on `ekdijwnjkgvyruvsneqz`. The invoker routine derives the owner from the verified session and uses the session's transaction lock to serialize with revocation. It locks this entry's tasks and compares their current text/IDs with the expected snapshot before applying changes. Retained items keep their source template links, types, completion and schedules; only their descriptions and modification timestamps may change. Catalogue tables are not updated. A stale snapshot returns `409 plan_conflict`; operation UUID reuse with different input returns `409 operation_conflict`. Private owner-scoped receipts retain the request hash so an exact retry returns the original success without replaying the update, even after a later edit. Receipt insertion and task updates commit or roll back together. Ordinary client/catalogue roles cannot call the routine or access receipts; the server role receives only description/updated_at column update grants on tasks.

The staging-only add/remove upgrade is [garden_plan_membership_staging.sql](drafts/garden_plan_membership_staging.sql), applied after the text-edit SQL. It replaces the save routine and adds DELETE permission for the server role on `garden_tasks`; ordinary client roles remain denied. Every deletion and insertion is scoped to the verified owner's entry and shares the existing atomic receipt. A newly added row has type `Care task`, care task `Other`, no source template link, no interval/due date, reminders off and completion false. A UUID already attached to another entry is rejected. Retained items preserve their identity, source, type, ordering, completion and schedules. The staging preflight rejects unknown foreign keys referencing tasks so it cannot silently delete later care history. The catalogue is never modified.

The Flutter editor keeps edits, additions and confirmed removals local until Save, freezes the desired plan and its IDs for retry after an unconfirmed response, and reloads after confirmed success. Access failures remove the editor; a conflict offers reload without overwriting saved data. Empty plans can now open the editor to add a personal task. Removing an item requires confirmation before changing the draft. The normal app entrypoint and hosted functions were not changed or deployed.

Checks: `flutter test test/private_care_plan_edit_test.dart`; `node --experimental-strip-types --test supabase/tests/garden_plan_edit_staging.test.mjs` (uses the existing test-only PGlite 0.3.15 installation under `build/catalogue-sql-test`). CI installs that exact test version. See the [staging review](drafts/garden_staging_review.md) for real PostgreSQL, HTTP and Chrome evidence and limitations.

## Local Plant Library request validation

`functions/_shared/plant_library_request.ts` validates the explicit `list` request already sent by Flutter's `PlantLibraryApi`: `action`, `query`, nullable `category`/`difficulty`, `limit` and `offset`. All six fields are required; extra fields are rejected. It trims search text, limits it to 100 Unicode code points, accepts the existing five categories/three difficulties, and requires a limit of 1–50 and a nonnegative safe-integer offset. Numbers are not coerced from strings.

This is a local pure module, not an HTTP handler or deployed endpoint. It does not query tables, authorize private access, approve publication or validate image rights. The future database adapter must independently enforce publication/photo eligibility and bind/escape literal search values. Rejecting unknown fields is not a substitute for those checks. No database columns or query implementation are assumed by this module.

## Local Plant Library HTTP handler

`functions/plant-library/handler.ts` exports `plantLibraryHandler({ allowedOrigins }, read)`. The injected async reader accepts the validated request and returns a public DTO containing `plants`, `catalogue_available` and `total_matches`. These are response-contract fields, not new database columns. The local entrypoint composes the reader with the PostgreSQL adapter below. Local read-only Supabase connection tests have passed; the function has not been deployed.

The handler reuses bounded JSON reading (16 KiB) and configured-origin checks, handles OPTIONS without a read, accepts POST, then validates before calling the reader once. Public catalogue reads need no Telegram session; this grants no access to private gardens. CORS is browser-origin handling, not user authorization.

Success returns `{ success: true, data: ... }` with the approved public plant/photo fields and validated pagination. Limit/offset come from the request, and next_offset is derived from the total. Rows must be ordered, unique, consistent with the page count and selected category/difficulty. Extra reader fields are omitted. Invalid/incomplete photo DTOs and responses larger than the Flutter adapter's 1 MiB ceiling fail closed. HTTPS/credit validation does not prove photo approval or licensing: the future trusted reader must enforce publication and image eligibility against the verified schema. Search matching/escaping and consistent database snapshots are also that reader's responsibility.

| Condition | Status / safe code |
| --- | --- |
| Invalid JSON or request contract | 400 / `invalid_request` |
| Unapproved browser origin | 403 / `origin_not_allowed` |
| Unsupported method | 405 / `method_not_allowed` |
| Oversized body | 413 / `request_too_large` |
| Wrong content type | 415 / `json_required` |
| Invalid origin configuration | 503 / `server_configuration_error` |
| Reader failure or invalid public result | 503 / `catalogue_unavailable` |

Errors are JSON with no-store headers. Raw reader exceptions are never returned. Read failures never become successful empty lists. HTTP tests inject synthetic readers and use in-memory Request/Response objects; no HTTP server, database or plant research is involved. Real network deadlines/rate limits and deployment remain future integration work.

## Local Plant Library database reader

`functions/plant-library/reader.ts` exports `createPlantLibraryReader(execute, resolvePhoto)`. It prepares a single PostgreSQL SELECT using the reviewed `public.plants` and `public.plant_photos` fields. It creates no database objects and writes no records.

- Plants require both `is_published = true` and `research_status = 'VERIFIED'`. Draft approval text is not publication permission.
- Photos require the same plant owner reference, `is_approved_for_publication = true`, `research_status = 'VERIFIED'`, `photo_role = 'PRIMARY'`, a Storage bucket/path, creator, licence and HTTPS source-page URL. Stage photos are never substitutes. Of eligible candidates, the lowest photo ID is selected deterministically; an unusable candidate produces a placeholder.
- The injected trusted resolver receives only the bucket/path and must verify file existence and suitable access. Missing, ineligible or unavailable photos produce `image: null`. With no resolver, all cards use placeholders. The source-page URL is a credit link, never the image URL. Unexpected resolver failures produce a safe read error.
- Query, category, difficulty, limit and offset are bound parameters in that order, never interpolated. Search uses literal case-insensitive substrings across common, scientific, alias and Khmer names; `%` and `_` have no wildcard meaning.
- Counts and the page come from one statement. Catalogue availability means at least one eligible plant exists before filters. Zero matches and an offset past the last result remain distinct from an unpublished catalogue. Rows are sorted by plant ID; photo IDs and SQL counts are returned as text to prevent bigint precision loss.
- The executor must return an array containing one aggregate row with boolean `catalogue_available`, text `total_matches` and parsed JSONB `plants`. The reader checks eligibility again and projects public fields only. It rejects malformed results with `503 catalogue_unavailable` rather than silently hiding errors as empty results.

The SELECT was separately validated read-only in the project's PostgreSQL 17.12 dashboard on 14 December 2026: parameter types were accepted, the live catalogue returned false/0/[], and SELECT-only synthetic fixtures checked publication/photo filtering, literal search and pagination. The observed plan took 0.280 ms for an empty eligible catalogue, not a load test. It ran as dashboard `postgres`, not the future connection role. Existing RLS and catalogue records were unchanged.

## Local Plant Library connection

For the Sydney staging project, run the entry point with `--staging-local` after the script path. This binds to `127.0.0.1:8000` and reads `STAGING_READER_DATABASE_URL` from the ignored `supabase/.env.staging.reader.local`. The mode accepts only the staging transaction pooler and the dedicated catalogue reader username. Each read verifies the database login, active role, read-only mode and RLS on both tables before sending the catalogue SELECT.

```powershell
$env:APP_ALLOWED_ORIGINS = 'https://dampka.netlify.app'
$libraryEnv = 'APP_ALLOWED_ORIGINS,STAGING_READER_DATABASE_URL,PGHOST,PGPORT,PGUSERNAME,PGUSER,PGDATABASE,PGPASSWORD,PGSSLNEGOTIATION,PGMAX_PIPELINE,PGBACKOFF,PGKEEP_ALIVE,PGDEBUG,PGFETCH_TYPES,PGPUBLICATIONS,PGTARGET_SESSION_ATTRS,PGTARGETSESSIONATTRS,PGAPPNAME,USERNAME,USER,LOGNAME'
npx.cmd --yes deno@2.6.0 run --frozen --config=supabase/functions/plant-library/deno.json --env-file=supabase/.env.staging.reader.local "--allow-env=$libraryEnv" --allow-net=127.0.0.1:8000,aws-1-ap-southeast-2.pooler.supabase.com:6543 supabase/functions/plant-library/index.ts --staging-local
```

From another PowerShell window, send a catalogue request. With the staging fixtures installed, expect `total_matches: 2` and plant IDs `A` and `D`. Stop the server with Ctrl+C when finished.

```powershell
Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8000/ -ContentType application/json -Body '{"action":"list","query":"","category":null,"difficulty":null,"limit":20,"offset":0}'
```

To use Chrome, set `APP_ALLOWED_ORIGINS` to `http://127.0.0.1:7357` in the backend terminal before starting it. In a second terminal run:

```powershell
flutter run -d chrome --web-hostname=127.0.0.1 --web-port=7357 -t tool/library_preview.dart --dart-define=LIBRARY_STAGING=true
```

The staging banner should appear above **Synthetic A** and **Synthetic D**. Try searching **Synthetic A**, then filtering by **Other** and **Easy**. Open a card to see its catalogue details, then use the back arrow to return to your results. The preview uses photo placeholders. Omit the Dart define to return to the mock preview.

The local staging entry point accepts `{"action":"detail","plant_id":"A"}` at the same URL. It returns a one-plant page using the existing publication and photo rules, plus ordered `care_items` (`item_type` and `description`) and `growth_stage_ids` arrays. It reads both arrays under RLS using the existing restricted catalogue role. Unknown and ineligible IDs return `404 plant_not_found`. List responses omit the detail arrays.

Open **Synthetic A** in Chrome to see two labelled synthetic care items and two applicable stages. **Synthetic D** is the published empty case and shows both sections as unavailable. Unpublished B and pending-review C remain hidden. The preview does not display draft stage guidance or schedule care actions. See the [staging detail rollout notes](drafts/catalogue_details_staging_review.md).

`connection.ts` composes HTTP validation, the reader and a lazy Postgres.js 3.4.8 client. `index.ts` is the Deno server entrypoint. `deno.json` and `deno.lock` pin the server dependency and its integrity; Flutter has no new dependency. The [Supabase connection guide](https://supabase.com/docs/guides/functions/connect-to-postgres) documents this driver approach.

Required server environment variables, by name only:

- `APP_ALLOWED_ORIGINS`: existing comma-separated HTTPS origin allowlist.
- `PLANT_LIBRARY_DATABASE_URL`: PostgreSQL connection URI for this project, with URL-encoded credentials, database `/postgres`, and no query string or fragment. Obtain the actual host/role from the dashboard's Connect panel; do not guess a region. The adapter accepts the project's direct host or a shared Supabase pooler host with this project's username suffix, ports 5432/6543. Never put it in Dart defines, Netlify frontend variables, logs or commits.

This connection does not use the Telegram bot token or service-role API key. A PostgreSQL password is a separate privileged server credential. Local verification used `postgres`, which bypasses RLS and has broad private-table permissions. No private records were read. A dedicated catalogue role and its policies remain proposed, not implemented; no role is created here, and a read-only transaction does not reduce the credential's permissions outside that transaction. Do not treat this broad credential as the production authorization configuration.

Valid reads reuse one pool per handler instance (`max: 1`, `prepare: false`, verified TLS, five-second connection timeout, 20-second idle timeout, 60-second connection lifetime). Each call uses its own read-only transaction and a transaction-local five-second statement limit; no persistent database setting is changed. The approved SQL and bound values stay separate. The method named `unsafe` is used only with fixed server SQL and separate parameters, never interpolated request text. Initialization failures can retry; connection/query errors are safe 503 responses. OPTIONS and invalid requests do not load the driver or connect.

`functions/plant-library/supabase_root_ca.ts` bundles the public Supabase Root 2021 CA, obtained from the project's Database Settings > SSL configuration certificate link. The driver receives it directly as `ssl.ca`, with `rejectUnauthorized: true`; no runtime download, external certificate file, `--cert`, extra secret or global trust-store change is needed. Hostname verification stays enabled. The certificate is public, not a private key or credential, and belongs in the backend source bundle.

The reviewed certificate expires on **26 April 2031**. Its SHA-256 certificate fingerprint is `80:70:25:AD:50:D4:ED:21:9D:2C:9C:7D:29:9C:00:4F:82:4E:B0:0C:F7:F6:5A:FE:F6:07:D0:7B:72:E6:CA:FA`. The unit test checks that fingerprint, CA status, self-signature and validity dates. Before expiry or a provider CA rotation: obtain the replacement through the official dashboard, review its source/fingerprint/validity, update the PEM module and fingerprint test together, then repeat positive and wrong-CA checks before any approved release. Never resolve trust failures by disabling certificate verification. See [Supabase SSL guidance](https://supabase.com/docs/guides/platform/ssl-enforcement).

On 16 December 2026, the actual adapter connected read-only using the bundled CA with no `--cert` and no external CA environment configuration: role `postgres`, read-only mode `on`, local handler status 200, catalogue unavailable, zero matches/plants and no next offset. A test-only unrelated CA was rejected with `UnknownIssuer` before authentication and returned safe status 503. The handler was called locally using Request/Response; this verifies real database TCP/TLS/authentication/SELECT, not a deployed HTTP endpoint or Flutter integration. No hosted data, roles, policies or settings changed.

Photo resolution remains deliberately unset, so cards use placeholders. No Storage requests or guessed public URLs are added. `config.toml` and hosted gateway settings remain unchanged; a future approved deployment must explicitly configure the public function's JWT gate, review role permissions, deadlines under queueing, rate limits and runtime network access. Do not deploy the folder as a finished production integration.

The loopback HTTP test uses a real Deno server on `127.0.0.1` with an ephemeral port and no database credentials. It verifies preflight, invalid input/origin and safe missing-connection failure. It cannot connect to Supabase because its network permission is restricted to loopback. Mock driver tests check pool options, transactions, bound values, initialization/retry and error sanitization; they do not test TCP/TLS or database grants.

## Database prerequisites

`drafts/catalogue_reader.sql` is the review copy of the catalogue authorization migration. It creates `dampka_catalogue_reader` with `NOLOGIN` and no RLS bypass, grants only the columns the Library query uses, and adds SELECT policies on the two catalogue tables. Plants must be published and verified. Photo rows must be approved, verified, PRIMARY, linked to an eligible plant, and have nonblank storage and credit fields. The reader still checks HTTPS URLs, and Storage resolution is a separate concern.

For staging preflight, permissions, login verification and rollback, see the [catalogue staging runbook](drafts/catalogue_staging_runbook.md). The integration test also executes the paired rollback and checks that RLS and fixture rows remain in place.

Run the draft and the actual Library query in an isolated, in-memory PostgreSQL fixture with the commands below. The test dependency stays under ignored `build/`. No live credentials are needed.

```powershell
npm.cmd --cache build/npm-cache install --prefix build/catalogue-sql-test --no-save --package-lock=false --ignore-scripts @electric-sql/pglite@0.3.15
node --experimental-strip-types --test supabase/tests/catalogue_reader_rls.test.mjs
```

This test uses `SET ROLE` to check SQL privileges and RLS. It covers eligible rows, excluded rows, hidden columns, denied writes and private reads, and the unchanged Library query. It does not validate a PostgreSQL password, hosted pooler, or the full production grant inventory.

`20261128202412_telegram_session_security.sql` depends on the pre-existing DamPka schema, including application user, session and garden tables. The full base schema and catalogue import are not included. Do not run it against an empty database or reapply it to an existing deployment without inspecting prerequisites and migration history.

The migration defines service-only `issue_telegram_session` and `app_session_action` functions and private replay tracking. Application tables retain RLS; client roles must not receive direct private-table or privileged RPC access. The gateway checks ownership within the database transaction. Do not disable RLS to enable client integration.

Existing catalogue records and relationships must be preserved. No production database dump or catalogue export is included.

## Tests

With Node 24.12.0 or a compatible version supporting TypeScript stripping:

```sh
node --experimental-strip-types --test supabase/tests/security.test.mjs supabase/tests/plant_library_request.test.mjs supabase/tests/plant_library_handler.test.mjs supabase/tests/plant_library_reader.test.mjs supabase/tests/plant_library_connection.test.mjs
```

These tests use synthetic credentials and no network access. They cover signature verification, freshness, request validation, session handling and safe server-credential forwarding.

Check the Library entrypoint and run the local HTTP test using Deno 2.6.0 (the commands below use the official npm-distributed CLI and may download it and the pinned driver):

```sh
npx --yes deno@2.6.0 check --frozen --config supabase/functions/plant-library/deno.json supabase/functions/plant-library/index.ts
npx --yes deno@2.6.0 test --frozen --config supabase/functions/plant-library/deno.json --allow-net=127.0.0.1 supabase/tests/plant_library_runtime_test.ts
```

These additional checks must be deliberately run against the intended environment:

- `tests/live_rejection_checks.mjs`: negative HTTP requests to the configured hosted functions.
- `tests/session_database.sql`: privileged SQL checks with synthetic rows inside a transaction ending in rollback. Inspect it before execution and retain the rollback.

Repository preparation does not execute migrations, alter hosted settings or deploy functions. Mobile behavior, live expiry/revocation, concurrency testing, public catalogue access, private uploads and offline synchronization remain incomplete. Positive Telegram Desktop sign-in and return-to-app behavior have been observed as described above.
