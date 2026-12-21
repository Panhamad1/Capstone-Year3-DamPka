import assert from 'node:assert/strict';
import { test } from 'node:test';
import { HttpError } from '../functions/_shared/http.ts';
import { catalogueSelect, createPlantLibraryReader } from '../functions/plant-library/reader.ts';
import { plantLibraryHandler } from '../functions/plant-library/handler.ts';

// Mock SELECT results, not a SQL engine. Tests inspect the parameterized query
// contract and exercise real reader/handler policy code with synthetic rows.
const input = (changes = {}) => ({ action: 'list', query: '', category: null,
  difficulty: null, limit: 20, offset: 0, ...changes });
const photo = (changes = {}) => ({ photo_id: '9007199254740993', plant_id: 'MOCK-001',
  is_approved_for_publication: true, research_status: 'VERIFIED', photo_role: 'PRIMARY',
  storage_bucket: 'mock-reference', storage_path: 'mock/image.png',
  creator: 'Synthetic credit', licence: 'Synthetic licence',
  source_page_url: 'https://example.invalid/source', ...changes });
const plant = (changes = {}) => ({ plant_id: 'MOCK-001', common_name: 'Synthetic example',
  scientific_name: 'Synthetic name', category: 'Other', difficulty: 'Easy',
  khmer_name: null, accepted_name_or_alias: null, is_published: true,
  research_status: 'VERIFIED', reference_photo: null, ...changes });
const page = (plants = [], changes = {}) => [{ catalogue_available: plants.length > 0,
  total_matches: String(plants.length), plants, ...changes }];
const unavailable = (error) => error instanceof HttpError && error.status === 503 && error.code === 'catalogue_unavailable';

test('one bound SELECT uses verified schema and mandatory publication/PRIMARY predicates', async () => {
  let calls = 0;
  const query = "🌱 %_ '); DROP TABLE plants; --";
  const reader = createPlantLibraryReader(async (sql, values) => {
    calls++;
    assert.equal(sql, catalogueSelect);
    assert.equal(sql.includes(query), false);
    assert.deepEqual(values, [query, 'Other', 'Easy', 2, 4]);
    assert.equal(Object.isFrozen(values), true);
    return page([], { catalogue_available: true, total_matches: '0' });
  });
  await reader(input({ query: ` ${query} `, category: 'Other', difficulty: 'Easy', limit: 2, offset: 4 }));
  assert.equal(calls, 1);
  assert.match(catalogueSelect, /is_published = true AND research_status = 'VERIFIED'/);
  assert.match(catalogueSelect, /ph\.plant_id = p\.plant_id/);
  assert.match(catalogueSelect, /ph\.is_approved_for_publication = true/);
  assert.match(catalogueSelect, /ph\.research_status = 'VERIFIED' AND ph\.photo_role = 'PRIMARY'/);
  assert.match(catalogueSelect, /ph\.photo_id::text/);
  assert.match(catalogueSelect, /ORDER BY ph\.photo_id LIMIT 1/);
  assert.match(catalogueSelect, /LIMIT \$4::integer OFFSET \$5::bigint/);
  assert.doesNotMatch(catalogueSelect, /\b(INSERT|UPDATE|DELETE|CREATE|ALTER|DROP|LIKE|ILIKE)\b/i);
  for (const name of ['common_name', 'scientific_name', 'accepted_name_or_alias', 'khmer_name']) {
    assert.ok(catalogueSelect.includes(`lower(${name})`) || catalogueSelect.includes(`coalesce(${name}, '')`));
  }
});

test('validates input again before calling an executor, even without the handler', async () => {
  let calls = 0;
  const reader = createPlantLibraryReader(async () => { calls++; return page(); });
  for (const value of [input({ include_unpublished: true }), input({ limit: 51 }), input({ category: 'invalid' })]) {
    await assert.rejects(() => reader(value), (error) => error.status === 400 && error.code === 'invalid_request');
  }
  assert.equal(calls, 0);
});

test('accepts empty catalogue, no matches and offset beyond end without conflating them', async () => {
  for (const [value, request, available, total] of [
    [page(), input(), false, 0],
    [page([], { catalogue_available: true }), input({ query: 'missing' }), true, 0],
    [page([], { catalogue_available: true, total_matches: '2' }), input({ offset: 50 }), true, 2],
  ]) {
    assert.deepEqual(await createPlantLibraryReader(async () => value)(request), {
      catalogue_available: available, total_matches: total, plants: [],
    });
  }
});

test('unpublished/unverified plant rows fail closed even if an executor returns them', async () => {
  let resolutions = 0;
  for (const changes of [{ is_published: false }, { is_published: 'true' },
    { research_status: 'PENDING_REVIEW' }, { research_status: 'NOT_FOUND' }]) {
    const reader = createPlantLibraryReader(async () => page([plant({ ...changes, reference_photo: photo() })]),
      async () => { resolutions++; return 'https://example.invalid/image.png'; });
    await assert.rejects(() => reader(input()), unavailable);
  }
  assert.equal(resolutions, 0);
});

test('missing photo or missing resolver produces a placeholder without guessed URLs', async () => {
  for (const reference_photo of [null, undefined, 'invalid', [], photo()]) {
    const result = await createPlantLibraryReader(async () => page([plant({ reference_photo })]))(input());
    assert.equal(result.plants[0].image, null);
  }
});

test('stage, unapproved, unverified, unrelated and incomplete photos are excluded before resolution', async () => {
  let resolutions = 0;
  const cases = [
    { photo_role: 'STAGE_REFERENCE' }, { photo_role: 'STAGE_REFERENCE_LEAD' },
    { is_approved_for_publication: false }, { research_status: 'PENDING_REVIEW' },
    { plant_id: 'MOCK-OTHER' }, { storage_path: '' }, { storage_bucket: null },
    { creator: ' ' }, { licence: null }, { source_page_url: 'http://example.invalid' },
    { source_page_url: 'https://user:pass@example.invalid' }, { photo_id: 9007199254740993 },
    { photo_id: '9223372036854775808' }, { photo_id: '0' },
  ];
  for (const changes of cases) {
    const reader = createPlantLibraryReader(async () => page([plant({ reference_photo: photo(changes) })]),
      async () => { resolutions++; return 'https://example.invalid/image.png'; });
    assert.equal((await reader(input())).plants[0].image, null);
  }
  assert.equal(resolutions, 0);
});

test('eligible PRIMARY photo resolves by Storage reference and preserves bigint ID and credit', async () => {
  const candidate = photo();
  const result = await createPlantLibraryReader(async () => page([plant({ reference_photo: candidate,
    internal_notes: 'not public', owner_id: 'not public' })]), async (reference) => {
    assert.deepEqual(reference, { bucket: 'mock-reference', path: 'mock/image.png' });
    assert.equal(Object.isFrozen(reference), true);
    return 'https://example.invalid/approved-image.png';
  })(input());
  assert.deepEqual(result.plants[0].image, { photo_id: candidate.photo_id,
    url: 'https://example.invalid/approved-image.png', creator: candidate.creator,
    licence: candidate.licence, source_page_url: candidate.source_page_url });
  for (const key of ['internal_notes', 'owner_id', 'reference_photo', 'is_published', 'research_status']) {
    assert.equal(Object.hasOwn(result.plants[0], key), false);
  }
});

test('unavailable or unsafe image URLs produce placeholders, never source-page fallbacks', async () => {
  for (const resolved of [null, '', 'http://example.invalid/image', 'https://u:p@example.invalid/image',
    'https://example.invalid/has space']) {
    const result = await createPlantLibraryReader(async () => page([plant({ reference_photo: photo() })]),
      async () => resolved)(input());
    assert.equal(result.plants[0].image, null);
  }
});

test('executor and unexpected resolver failures return a safe error instead of empty success', async () => {
  const fail = async () => { throw new Error('synthetic private connection detail'); };
  await assert.rejects(() => createPlantLibraryReader(fail)(input()), unavailable);
  await assert.rejects(() => createPlantLibraryReader(async () => page([plant({ reference_photo: photo() })]), fail)(input()), unavailable);
});

test('invalid row sets, count precision, ordering and requested filter mismatches fail closed', async () => {
  const cases = [null, [], page([], { total_matches: 0 }), page([], { total_matches: '9007199254740992' }),
    page([], { total_matches: '01' }), page([], { total_matches: '1' }),
    page([plant()], { catalogue_available: false }), page([plant(), plant()]),
    page([plant({ plant_id: 'B' }), plant({ plant_id: 'A' })]),
    page([plant({ khmer_name: undefined })]), page([plant({ common_name: '' })])];
  for (const value of cases) await assert.rejects(() => createPlantLibraryReader(async () => value)(input()), unavailable);
  await assert.rejects(() => createPlantLibraryReader(async () => page([plant()]))(input({ category: 'Indoor (on floor)' })), unavailable);
  await assert.rejects(() => createPlantLibraryReader(async () => page([plant()]))(input({ difficulty: 'Hard' })), unavailable);
});

test('reader integrates with HTTP handler and derives a consistent next page', async () => {
  const reader = createPlantLibraryReader(async () => page([plant({ reference_photo: photo() })],
    { total_matches: '2' }), async () => 'https://example.invalid/image.png');
  const handler = plantLibraryHandler({ allowedOrigins: 'https://dampka.netlify.app' }, reader);
  const response = await handler(new Request('https://example.invalid', { method: 'POST',
    headers: { origin: 'https://dampka.netlify.app', 'content-type': 'application/json' },
    body: JSON.stringify(input({ limit: 1 })) }));
  assert.equal(response.status, 200);
  const body = await response.json();
  assert.equal(body.data.next_offset, 1);
  assert.equal(body.data.total_matches, 2);
  assert.equal(body.data.plants[0].image.photo_id, '9007199254740993');
});
