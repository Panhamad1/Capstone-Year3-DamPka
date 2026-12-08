// Synthetic credentials only. Tests never contact Telegram or Supabase.
import assert from 'node:assert/strict';
import { createHmac } from 'node:crypto';
import { test } from 'node:test';
import { verifyTelegram } from '../functions/_shared/telegram.ts';
import { sha256 } from '../functions/_shared/crypto.ts';
import { readJson, cors } from '../functions/_shared/http.ts';
import { settings, databaseRpc } from '../functions/_shared/backend.ts';
import { authHandler } from '../functions/telegram-auth/handler.ts';
import { apiHandler } from '../functions/dampka-api/handler.ts';

const bot = 'synthetic-test-bot-token';
const now = 1800000000;
const origin = 'https://dampka.netlify.app';
const config = {
  allowedOrigins: origin,
  botToken: bot,
  serviceKey: 'synthetic-server-credential',
  supabaseUrl: 'https://example.invalid',
};

// Independent Node HMAC implementation, separate from the production verifier.
function launch(fields = {}) {
  const params = new URLSearchParams({
    auth_date: String(now),
    user: JSON.stringify({ id: 123456, first_name: 'Test', last_name: 'Gardener' }),
    query_id: 'synthetic-launch',
    ...fields,
  });
  const text = [...params].sort(([a], [b]) => a < b ? -1 : a > b ? 1 : 0)
    .map(([key, value]) => `${key}=${value}`).join('\n');
  const secret = createHmac('sha256', 'WebAppData').update(bot).digest();
  params.set('hash', createHmac('sha256', secret).update(text).digest('hex'));
  return params.toString();
}

function request(body, token, requestOrigin = origin) {
  return new Request('https://example.invalid/functions/v1/test', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      ...(requestOrigin ? { Origin: requestOrigin } : {}),
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: JSON.stringify(body),
  });
}

const rejectsWith = (code) => (error) => error.code === code;

test('verifies independent Telegram signature and extracts verified identity', async () => {
  const identity = await verifyTelegram(launch(), bot, now);
  assert.equal(identity.telegramUserId, '123456');
  assert.equal(identity.displayName, 'Test Gardener');
  assert.match(identity.launchHash, /^[0-9a-f]{64}$/);
});

test('parameter order cannot change the replay fingerprint', async () => {
  const data = launch();
  const reordered = new URLSearchParams([...new URLSearchParams(data)].reverse()).toString();
  assert.equal((await verifyTelegram(data, bot, now)).launchHash,
    (await verifyTelegram(reordered, bot, now)).launchHash);
});

test('includes Telegram signature parameter in the bot HMAC data check', async () => {
  const data = launch({ signature: 'synthetic-telegram-signature' });
  await verifyTelegram(data, bot, now);
  const changed = new URLSearchParams(data);
  changed.set('signature', 'tampered');
  await assert.rejects(verifyTelegram(changed.toString(), bot, now), rejectsWith('telegram_signature_invalid'));
});

test('rejects modified identity and the wrong bot key', async () => {
  const params = new URLSearchParams(launch());
  params.set('user', JSON.stringify({ id: 999 }));
  await assert.rejects(verifyTelegram(params.toString(), bot, now), rejectsWith('telegram_signature_invalid'));
  await assert.rejects(verifyTelegram(launch(), 'wrong-test-key', now), rejectsWith('telegram_signature_invalid'));
});

test('rejects duplicate fields', async () => {
  await assert.rejects(verifyTelegram(`${launch()}&user=anything`, bot, now), rejectsWith('duplicate_fields'));
});

test('rejects expired and future data, including exact freshness boundaries', async () => {
  await verifyTelegram(launch({ auth_date: String(now - 300) }), bot, now);
  await verifyTelegram(launch({ auth_date: String(now + 30) }), bot, now);
  for (const auth_date of [String(now - 301), String(now + 31), '1e9', '', '0']) {
    await assert.rejects(verifyTelegram(launch({ auth_date }), bot, now), rejectsWith('invalid_or_expired_telegram_data'));
  }
});

test('rejects malformed verified user data and unsafe IDs', async () => {
  for (const user of ['{', 'null', '{"id":0}', '{"id":-1}', '{"id":"123"}', '{"id":9007199254740992}']) {
    await assert.rejects(verifyTelegram(launch({ user }), bot, now), rejectsWith('invalid_telegram_user'));
  }
});

test('origin configuration fails closed and native requests still require authentication', () => {
  assert.throws(() => cors(request({}), ''), rejectsWith('server_configuration_error'));
  assert.throws(() => cors(request({}), '*'), rejectsWith('server_configuration_error'));
  assert.throws(() => cors(request({}, null, 'https://other.invalid'), origin), rejectsWith('origin_not_allowed'));
  assert.equal(cors(request({}, null, null), origin)['Access-Control-Allow-Origin'], undefined);
});

test('bounded stream reading rejects oversized, malformed and non-object JSON', async () => {
  await assert.rejects(readJson(request({ huge: 'x'.repeat(20000) })), rejectsWith('request_too_large'));
  for (const body of ['{', 'null', '[]']) {
    await assert.rejects(readJson(new Request('https://example.invalid', {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body,
    })), rejectsWith('invalid_request'));
  }
});

test('requires JSON content type', async () => {
  await assert.rejects(readJson(new Request('https://example.invalid', {
    method: 'POST', body: '{}',
  })), rejectsWith('json_required'));
});

test('sign-in sends only a token hash to the database and disables response caching', async () => {
  let arguments_;
  const handler = authHandler(config, async (name, args) => {
    assert.equal(name, 'issue_telegram_session');
    arguments_ = args;
    return { user_id: 'test-user-id', expires_at: '2027-01-01T00:00:00Z' };
  }, () => now * 1000);
  const result = await handler(request({ initData: launch() }));
  assert.equal(result.status, 200);
  assert.equal(result.headers.get('cache-control'), 'no-store');
  const body = await result.json();
  assert.match(body.session_token, /^[A-Za-z0-9_-]{43}$/);
  assert.equal(arguments_.p_token_hash, await sha256(body.session_token));
  assert.equal(arguments_.p_telegram_user_id, '123456');
  assert.equal(arguments_.p_auth_date, now);
  assert.equal(JSON.stringify(arguments_).includes(body.session_token), false);
});

test('invalid Telegram signatures never reach database RPC', async () => {
  let calls = 0;
  const handler = authHandler(config, async () => { calls++; }, () => now * 1000);
  const params = new URLSearchParams(launch());
  params.set('hash', '0'.repeat(64));
  assert.equal((await handler(request({ initData: params.toString() }))).status, 401);
  assert.equal(calls, 0);
});

test('maps replay, throttling and stale database validation to safe responses', async () => {
  for (const [error, status] of [['launch_already_used', 409], ['session_rate_limited', 429], ['invalid_telegram_data', 401]]) {
    const handler = authHandler(config, async () => ({ error }), () => now * 1000);
    assert.equal((await handler(request({ initData: launch() }))).status, status);
  }
});

test('preflight succeeds for the approved origin, other methods fail', async () => {
  const handler = authHandler(config, async () => assert.fail('unexpected database call'));
  const preflight = await handler(new Request('https://example.invalid', { method: 'OPTIONS', headers: { Origin: origin } }));
  assert.equal(preflight.status, 204);
  assert.equal(preflight.headers.get('access-control-allow-origin'), origin);
  assert.equal((await handler(new Request('https://example.invalid'))).status, 405);
});

test('private API rejects missing, malformed and JWT-shaped tokens before RPC', async () => {
  const handler = apiHandler(config, async () => assert.fail('unexpected database call'));
  for (const token of [null, 'short', 'header.payload.signature']) {
    assert.equal((await handler(request({ action: 'gardens.list' }, token))).status, 401);
  }
});

test('private API refuses user impersonation and unsupported actions', async () => {
  const handler = apiHandler(config, async () => assert.fail('unexpected database call'));
  for (const body of [{ action: 'gardens.list', user_id: 'another-user' }, { action: 'gardens.delete' },
    { action: 'gardens.get', garden_entry_id: 'invalid' }]) {
    assert.equal((await handler(request(body, 'A'.repeat(43)))).status, 400);
  }
});

test('private API passes a hash and action only, with no claimed owner', async () => {
  const handler = apiHandler(config, async (name, args) => {
    assert.equal(name, 'app_session_action');
    assert.deepEqual(args, { p_token_hash: await sha256('A'.repeat(43)), p_action: 'gardens.list', p_garden_entry_id: null });
    return { entries: [] };
  });
  assert.deepEqual(await (await handler(request({ action: 'gardens.list' }, 'A'.repeat(43)))).json(), { entries: [] });
});

test('private API hides expired/revoked session details and cross-user record existence', async () => {
  for (const [error, status] of [['invalid_session', 401], ['not_found', 404]]) {
    const handler = apiHandler(config, async () => ({ error }));
    const result = await handler(request({ action: 'gardens.get', garden_entry_id: '12345678-1234-1234-1234-123456789abc' }, 'A'.repeat(43)));
    assert.equal(result.status, status);
    assert.deepEqual(await result.json(), { error });
  }
});

test('secret fallback requires the named default key', () => {
  const env = { SUPABASE_SECRET_KEYS: JSON.stringify({ arbitrary: 'synthetic-test-key' }) };
  assert.equal(settings((name) => env[name]).serviceKey, '');
});

test('privileged RPC never forwards the user token and keeps new secret keys out of bearer headers', async () => {
  const originalFetch = globalThis.fetch;
  try {
    for (const serviceKey of ['synthetic-legacy-jwt', 'sb_secret_synthetic_test_key']) {
      globalThis.fetch = async (_url, options) => {
        assert.equal(options.headers.apikey, serviceKey);
        assert.equal(options.headers.Authorization,
          serviceKey.startsWith('sb_secret_') ? undefined : `Bearer ${serviceKey}`);
        return Response.json({ success: true });
      };
      await databaseRpc({ ...config, serviceKey })('app_session_action', { p_token_hash: 'a'.repeat(64) });
    }
  } finally {
    globalThis.fetch = originalFetch;
  }
});
