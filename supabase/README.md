# DamPka backend

Supabase Edge Functions and database security code for Telegram sessions and private garden reads.

## Layout

- `functions/telegram-auth/`: Telegram launch verification and session issuance.
- `functions/dampka-api/`: authenticated session operations and garden reads.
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

Unexpected fields and client-supplied owner IDs are rejected. Invalid, expired or revoked sessions return 401. Absent entries and entries owned by another user return the same 404. Catalogue reads, garden mutations, uploads and synchronization are unsupported.

## Database prerequisites

`20261128202412_telegram_session_security.sql` depends on the pre-existing DamPka schema, including application user, session and garden tables. The full base schema and catalogue import are not included. Do not run it against an empty database or reapply it to an existing deployment without inspecting prerequisites and migration history.

The migration defines service-only `issue_telegram_session` and `app_session_action` functions and private replay tracking. Application tables retain RLS; client roles must not receive direct private-table or privileged RPC access. The gateway checks ownership within the database transaction. Do not disable RLS to enable client integration.

Existing catalogue records and relationships must be preserved. No production database dump or catalogue export is included.

## Tests

With Node 24.12.0 or a compatible version supporting TypeScript stripping:

```sh
node --experimental-strip-types --test supabase/tests/security.test.mjs
```

These tests use synthetic credentials and no network access. They cover signature verification, freshness, request validation, session handling and safe server-credential forwarding.

These additional checks must be deliberately run against the intended environment:

- `tests/live_rejection_checks.mjs`: negative HTTP requests to the configured hosted functions.
- `tests/session_database.sql`: privileged SQL checks with synthetic rows inside a transaction ending in rollback. Inspect it before execution and retain the rollback.

Repository preparation does not execute migrations, alter hosted settings or deploy functions. Mobile behavior, live expiry/revocation, concurrency testing, public catalogue access, private uploads and offline synchronization remain incomplete. Positive Telegram Desktop sign-in and return-to-app behavior have been observed as described above.
