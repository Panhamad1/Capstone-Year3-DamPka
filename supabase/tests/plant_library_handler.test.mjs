import assert from 'node:assert/strict';
import { test } from 'node:test';
import { HttpError } from '../functions/_shared/http.ts';
import { plantLibraryHandler } from '../functions/plant-library/handler.ts';

const origin = 'https://dampka.netlify.app';
const config = { allowedOrigins: origin };
const input = (changes = {}) => ({
  action: 'list', query: '', category: null, difficulty: null,
  limit: 20, offset: 0, ...changes,
});
const plant = (id = 'MOCK-001', changes = {}) => ({
  plant_id: id, common_name: 'Synthetic example', scientific_name: 'Synthetic name',
  category: 'Other', difficulty: null, accepted_name_or_alias: null,
  khmer_name: null, image: null, ...changes,
});
const page = (changes = {}) => ({ plants: [], catalogue_available: false, total_matches: 0, ...changes });
const request = (value = input(), options = {}) => new Request('https://example.invalid/plant-library', {
  method: 'POST', headers: { origin, 'content-type': 'application/json' },
  body: JSON.stringify(value), ...options,
});
function mockReader(value = page()) {
  const calls = [];
  return { calls, read: async (query) => { calls.push(query); return value; } };
}
async function error(result, status, code) {
  assert.equal(result.status, status);
  assert.deepEqual(await result.json(), { error: code });
  assert.equal(result.headers.get('cache-control'), 'no-store');
  assert.equal(result.headers.get('x-content-type-options'), 'nosniff');
}

test('public POST delegates once using normalized DTO, without session or headers', async () => {
  const mock = mockReader(page({ plants: [plant()], catalogue_available: true, total_matches: 1 }));
  const result = await plantLibraryHandler(config, mock.read)(request(input({ query: '  example  ' })));
  assert.equal(result.status, 200);
  assert.deepEqual(mock.calls, [input({ query: 'example' })]);
  const body = await result.json();
  assert.deepEqual(body, { success: true, data: {
    plants: [plant()], catalogue_available: true, total_matches: 1,
    limit: 20, offset: 0, next_offset: null,
  } });
  assert.equal(result.headers.get('access-control-allow-origin'), origin);
  assert.match(result.headers.get('content-type'), /application\/json/);
  assert.equal(result.headers.get('cache-control'), 'no-store');
});

test('OPTIONS and wrong methods never invoke reader', async () => {
  const mock = mockReader();
  const handler = plantLibraryHandler(config, mock.read);
  const preflight = await handler(new Request('https://example.invalid', { method: 'OPTIONS', headers: { origin } }));
  assert.equal(preflight.status, 204);
  assert.equal(await preflight.text(), '');
  assert.equal(preflight.headers.get('access-control-allow-methods'), 'POST, OPTIONS');
  const get = await handler(new Request('https://example.invalid', { headers: { origin } }));
  assert.equal(get.headers.get('allow'), 'POST, OPTIONS');
  await error(get, 405, 'method_not_allowed');
  assert.equal(mock.calls.length, 0);
});

test('unapproved origins and invalid CORS configuration fail before reads', async () => {
  const mock = mockReader();
  const denied = await plantLibraryHandler(config, mock.read)(request(input(), {
    headers: { origin: 'https://unapproved.invalid', 'content-type': 'application/json' },
  }));
  assert.equal(denied.headers.get('access-control-allow-origin'), null);
  await error(denied, 403, 'origin_not_allowed');
  await error(await plantLibraryHandler({ allowedOrigins: '' }, mock.read)(request()), 503, 'server_configuration_error');
  const native = await plantLibraryHandler(config, mock.read)(request(input(), { headers: { 'content-type': 'application/json' } }));
  assert.equal(native.status, 200); // Public reads do not require a Telegram session.
  assert.equal(mock.calls.length, 1);
});

test('JSON content, bytes and syntax are checked before any mock database read', async () => {
  const mock = mockReader();
  const handler = plantLibraryHandler(config, mock.read);
  const cases = [
    [request(input(), { headers: { origin, 'content-type': 'text/plain' } }), 415, 'json_required'],
    [request(input(), { body: '{' }), 400, 'invalid_request'],
    [request(null), 400, 'invalid_request'],
    [request([]), 400, 'invalid_request'],
    [request(input(), { body: new Uint8Array([0xff]) }), 400, 'invalid_request'],
    [request(input(), { body: 'x'.repeat(16385) }), 413, 'request_too_large'],
    [request(input(), { headers: { origin, 'content-type': 'application/json', 'content-length': '16385' } }), 413, 'request_too_large'],
  ];
  for (const [req, status, code] of cases) await error(await handler(req), status, code);
  assert.equal(mock.calls.length, 0);
});

test('invalid request fields never reach the reader', async () => {
  const mock = mockReader();
  const handler = plantLibraryHandler(config, mock.read);
  for (const value of [input({ action: 'delete' }), input({ limit: 51 }), input({ offset: -1 }),
    input({ category: 'Unknown' }), input({ query: '🌱'.repeat(101) }), input({ owner_id: 'someone' }),
    input({ include_unpublished: true })]) {
    const result = await handler(request(value));
    assert.equal(result.headers.get('access-control-allow-origin'), origin);
    await error(result, 400, 'invalid_request');
  }
  assert.equal(mock.calls.length, 0);
});

test('reader failure or malicious exception becomes a safe error, never empty success', async () => {
  for (const secretError of [new Error('synthetic SQL/private detail'), new HttpError(400, 'synthetic sensitive detail')]) {
    const handler = plantLibraryHandler(config, async () => { throw secretError; });
    const result = await handler(request());
    assert.equal(result.headers.get('access-control-allow-origin'), origin);
    await error(result, 503, 'catalogue_unavailable');
  }
});

test('catalogue-empty, no matches and beyond-last-page remain distinct successful states', async () => {
  for (const [value, query, available] of [
    [page(), input(), false],
    [page({ catalogue_available: true }), input({ query: 'missing' }), true],
    [page({ catalogue_available: true, total_matches: 2 }), input({ offset: 50 }), true],
  ]) {
    const result = await plantLibraryHandler(config, mockReader(value).read)(request(query));
    assert.equal(result.status, 200);
    const body = await result.json();
    assert.equal(body.data.catalogue_available, available);
    assert.equal(body.data.total_matches, value.total_matches);
    assert.deepEqual(body.data.plants, []);
    assert.equal(body.data.next_offset, null);
  }
});

test('pagination is derived from validated input and reader counts', async () => {
  const mock = mockReader(page({ plants: [plant('MOCK-003'), plant('MOCK-004')], catalogue_available: true,
    total_matches: 5, next_offset: 'untrusted', limit: 999 }));
  const result = await plantLibraryHandler(config, mock.read)(request(input({ limit: 2, offset: 2 })));
  const body = await result.json();
  assert.equal(result.status, 200);
  assert.equal(body.data.next_offset, 4);
  assert.equal(body.data.limit, 2);
  assert.equal(body.data.offset, 2);
});

test('projects only public plant/photo fields and retains bigint photo identifiers as strings', async () => {
  const image = { photo_id: '9007199254740993', url: 'https://example.invalid/mock.png',
    creator: 'Synthetic test credit', licence: 'Synthetic test licence', source_page_url: 'https://example.invalid/source' };
  const mock = mockReader(page({ catalogue_available: true, total_matches: 1,
    plants: [plant('MOCK-001', { image: { ...image, internal_note: 'private' }, owner_id: 'private' })], internal_note: 'private' }));
  const result = await plantLibraryHandler(config, mock.read)(request());
  const body = await result.json();
  assert.deepEqual(body.data.plants, [plant('MOCK-001', { image })]);
  assert.equal(Object.hasOwn(body.data, 'internal_note'), false);
});

test('malformed reader output, inconsistent counts, ordering and filter mismatches fail closed', async () => {
  const withPlants = (plants, extra = {}) => page({ plants, catalogue_available: true, total_matches: plants.length, ...extra });
  for (const value of [null, {}, page({ total_matches: -1 }), page({ total_matches: 1 }),
    withPlants([plant()], { total_matches: 2 }), withPlants([plant('B'), plant('A')]),
    withPlants([plant('A'), plant('A')]), withPlants([plant('A', { category: 'invalid' })]),
    withPlants([plant('A', { image: { photo_id: '1', url: 'http://unsafe.invalid' } })]),
    withPlants([plant('A', { image: undefined })]), withPlants([plant('A', { common_name: '' })])]) {
    await error(await plantLibraryHandler(config, mockReader(value).read)(request()), 503, 'catalogue_unavailable');
  }
  await error(await plantLibraryHandler(config, mockReader(withPlants([plant()])).read)(
    request(input({ category: 'Indoor (on floor)' }))), 503, 'catalogue_unavailable');
});

test('oversized public responses are rejected before returning to Flutter', async () => {
  const mock = mockReader(page({ plants: [plant('A', { common_name: 'x'.repeat(1024 * 1024) })],
    catalogue_available: true, total_matches: 1 }));
  await error(await plantLibraryHandler(config, mock.read)(request()), 503, 'catalogue_unavailable');
});
