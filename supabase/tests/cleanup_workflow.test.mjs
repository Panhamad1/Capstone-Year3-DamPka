import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { runInNewContext } from 'node:vm';

const yaml = readFileSync(new URL('../../.github/workflows/photo-cleanup.yml', import.meta.url), 'utf8').replaceAll('\r', '');
const script = yaml.split("<<'JS'\n")[1].split('\n          JS')[0];
const token = 'x'.repeat(43);
function run(value, fetch) {
  return runInNewContext('(async()=>{' + script + '\n})()', {
    process: { env: { CLEANUP_TOKEN: value } }, fetch, AbortSignal,
  });
}

test('cleanup requires explicit master opt-in and no repository checkout', () => {
  assert.ok(yaml.includes("if: github.ref == 'refs/heads/master' && vars.DAMPKA_CLEANUP_ENABLED == 'true'"));
  assert.ok(yaml.includes('permissions: {}'));
  assert.doesNotMatch(yaml, /uses:|pull_request|push:/);
});

test('one bounded request to the intended endpoint, no redirects', async () => {
  const calls = [];
  await run(token, async (url, options) => {
    calls.push({url, options});
    return {status:204};
  });
  assert.equal(calls.length, 1);
  const {url, options} = calls[0];
  assert.equal(url, 'https://kugffyrzcegwykinenjs.supabase.co/functions/v1/capstone/photo-cleanup');
  assert.equal(options.method, 'POST');
  assert.equal(options.headers['x-dampka-cleanup-token'], token);
  assert.equal(options.redirect, 'error');
  assert.ok(options.signal instanceof AbortSignal);
});

test('cleanup refuses malformed secrets and reports only safe errors', async () => {
  for (const bad of [undefined, '', 'bad', token+'x']) {
    await assert.rejects(run(bad, assert.fail), /secret missing or invalid/);
  }
  await assert.rejects(run(token, async () => ({status:401})), /HTTP 401/);
  await assert.rejects(run(token, async () => {throw Error(token);}),
    e => e.message === 'Cleanup request failed');
});
