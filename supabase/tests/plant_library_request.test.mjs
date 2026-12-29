// Pure request-contract tests. No credentials, HTTP or database calls.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { HttpError } from '../functions/_shared/http.ts';
import {
  parsePlantLibraryRequest,
  plantLibraryCategories,
  plantLibraryDifficulties,
} from '../functions/_shared/plant_library_request.ts';

const request = (changes = {}) => ({
  action: 'list', query: '', category: null, difficulty: null,
  limit: 20, offset: 0, ...changes,
});
const rejects = (value) => assert.throws(
  () => parsePlantLibraryRequest(value),
  (error) => error instanceof HttpError && error.status === 400 && error.code === 'invalid_request',
);

test('accepts the current client shape and normalizes a search without mutating input', () => {
  const input = request({ query: '  Mint  ' });
  const parsed = parsePlantLibraryRequest(input);
  assert.equal(parsed.query, 'Mint');
  assert.equal(input.query, '  Mint  ');
  assert.equal(Object.isFrozen(parsed), true);
  assert.deepEqual(parsePlantLibraryRequest(request({ query: '  ' })), request());
});

test('accepts all five categories and difficulties, with null meaning no filter', () => {
  for (const category of [null, ...plantLibraryCategories]) {
    for (const difficulty of [null, ...plantLibraryDifficulties]) {
      const input = request({ category, difficulty });
      assert.deepEqual(parsePlantLibraryRequest(input), input);
    }
  }
});

test('counts Unicode code points and preserves literal search punctuation', () => {
  assert.equal(parsePlantLibraryRequest(request({ query: '🌱'.repeat(100) })).query.length, 200);
  rejects(request({ query: '🌱'.repeat(101) }));
  for (const query of ['%_', "Mint' OR true", 'ជីអង្កាម']) {
    assert.equal(parsePlantLibraryRequest(request({ query })).query, query);
  }
  // The later database adapter must bind/escape search values. This parser is
  // not SQL-injection protection and must not turn % or _ into wildcard rules.
});

test('rejects omitted fields and added client-controlled authorization/publication fields', () => {
  for (const key of Object.keys(request())) {
    const input = request();
    delete input[key];
    rejects(input);
  }
  for (const key of ['owner_id', 'user_id', 'published', 'include_unpublished', 'select']) {
    rejects({ ...request(), [key]: 'untrusted' });
  }
});

test('rejects malformed object, action, search and filters with one safe error', () => {
  for (const input of [null, undefined, [], 'list', 1, true]) rejects(input);
  for (const action of ['get', 'LIST', null, 1]) rejects(request({ action }));
  for (const query of [null, 1, [], {}, 'x'.repeat(101)]) rejects(request({ query }));
  for (const category of ['', 'Indoor', 'Other ', 1, [], {}]) rejects(request({ category }));
  for (const difficulty of ['', 'easy', 'Easy ', 1, [], {}]) rejects(request({ difficulty }));
});

test('enforces integer page limits and lossless nonnegative offsets without coercion', () => {
  for (const limit of [1, 50]) assert.equal(parsePlantLibraryRequest(request({ limit })).limit, limit);
  for (const offset of [0, 20, Number.MAX_SAFE_INTEGER]) {
    assert.equal(parsePlantLibraryRequest(request({ offset })).offset, offset);
  }
  for (const limit of [0, -1, 51, 1.5, '20', null, NaN, Infinity]) rejects(request({ limit }));
  for (const offset of [-1, 1.5, '0', null, NaN, Infinity, Number.MAX_SAFE_INTEGER + 1]) rejects(request({ offset }));
});

test('backend filter lists stay aligned with the existing Flutter contract', () => {
  const dart = readFileSync(new URL('../../lib/data/models/plant_summary.dart', import.meta.url), 'utf8');
  function values(name) {
    const section = dart.match(new RegExp(`const ${name} = \\[([\\s\\S]*?)\\];`));
    assert.ok(section, `Missing Dart contract: ${name}`);
    return [...section[1].matchAll(/'([^']*)'/g)].map((match) => match[1]);
  }
  assert.deepEqual(plantLibraryCategories, values('plantLibraryCategories'));
  assert.deepEqual(plantLibraryDifficulties, values('plantLibraryDifficulties'));
});
