// Negative-only live checks. No real launch data, credentials or private records.
import assert from 'node:assert/strict';

const base = 'https://kugffyrzcegwykinenjs.supabase.co/functions/v1';
const origin = 'https://dampka.netlify.app';
const checks = [
  ['auth preflight', 'telegram-auth', { method: 'OPTIONS', headers: { Origin: origin } }, 204, null],
  ['auth wrong origin', 'telegram-auth', { method: 'OPTIONS', headers: { Origin: 'https://other.invalid' } }, 403, 'origin_not_allowed'],
  ['auth wrong method', 'telegram-auth', { method: 'GET', headers: { Origin: origin } }, 405, 'method_not_allowed'],
  ['auth malformed JSON', 'telegram-auth', { method: 'POST', headers: { Origin: origin, 'Content-Type': 'application/json' }, body: '{' }, 400, 'invalid_request'],
  ['auth invalid launch', 'telegram-auth', { method: 'POST', headers: { Origin: origin, 'Content-Type': 'application/json' }, body: JSON.stringify({ initData: 'invalid' }) }, 401, 'invalid_or_expired_telegram_data'],
  ['api preflight', 'dampka-api', { method: 'OPTIONS', headers: { Origin: origin } }, 204, null],
  ['api missing session', 'dampka-api', { method: 'POST', headers: { Origin: origin, 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'gardens.list' }) }, 401, 'invalid_session'],
  ['api unknown session', 'dampka-api', { method: 'POST', headers: { Origin: origin, 'Content-Type': 'application/json', Authorization: `Bearer ${'A'.repeat(43)}` }, body: JSON.stringify({ action: 'gardens.list' }) }, 401, 'invalid_session'],
];

let failures = 0;
for (const [label, functionName, request, status, code] of checks) {
  const result = await fetch(`${base}/${functionName}`, { ...request, signal: AbortSignal.timeout(20000) });
  const body = await result.text();
  try {
    assert.equal(result.status, status);
    if (code) assert.equal(JSON.parse(body).error, code);
    if (request.headers.Origin === origin) assert.equal(result.headers.get('access-control-allow-origin'), origin);
    if (code) assert.equal(result.headers.get('cache-control'), 'no-store');
    console.log(`PASS ${label}: ${result.status}`);
  } catch {
    failures++;
    // Only negative tests run here. Print known error codes, never raw response bodies.
    let error = 'unrecognized_response';
    try { error = JSON.parse(body).error ?? error; } catch { /* no raw output */ }
    console.log(`FAIL ${label}: HTTP ${result.status}, code ${String(error).slice(0,80)}`);
  }
}
if (failures) process.exitCode = 1;
