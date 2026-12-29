import assert from 'node:assert/strict';
import { test } from 'node:test';
import { createPlantLibraryBackend } from '../functions/plant-library/connection.ts';
import { catalogueSelect } from '../functions/plant-library/reader.ts';
import { SUPABASE_ROOT_CA } from '../functions/plant-library/supabase_root_ca.ts';
import { X509Certificate } from 'node:crypto';

const origin = 'https://dampka.netlify.app';
// Synthetic credential only; these tests never connect to a database.
const url = 'postgresql://test.kugffyrzcegwykinenjs:synthetic@aws-0-test.pooler.supabase.com:6543/postgres';
const input = { action: 'list', query: '', category: null, difficulty: null, limit: 20, offset: 0 };
const request = (changes = {}, options = {}) => new Request('https://example.invalid/library', {
  method: 'POST', headers: { origin, 'content-type': 'application/json' },
  body: JSON.stringify({ ...input, ...changes }), ...options,
});
const get = (value = url) => (key) => ({ APP_ALLOWED_ORIGINS: origin, PLANT_LIBRARY_DATABASE_URL: value })[key];
const page = [{ catalogue_available: false, total_matches: '0', plants: [] }];

const stagingUrl = 'postgresql://dampka_catalogue_reader.ekdijwnjkgvyruvsneqz:synthetic@aws-1-ap-southeast-2.pooler.supabase.com:6543/postgres';
const stagingEnv = (value) => (key) => ({
  APP_ALLOWED_ORIGINS: origin,
  PLANT_LIBRARY_DATABASE_URL: url,
  STAGING_READER_DATABASE_URL: value,
})[key];

test('local staging mode rejects wrong projects, roles and missing staging credentials before connecting', async () => {
  for (const value of [url, undefined, stagingUrl.replace('dampka_catalogue_reader.', 'postgres.')]) {
    let loaded = false;
    const backend = createPlantLibraryBackend(stagingEnv(value), async () => {
      loaded = true;
      throw new Error('unexpected connection');
    }, { staging: true });
    assert.equal((await backend(request())).status, 503);
    assert.equal(loaded, false);
  }
});

test('the HTTP preview origin is allowed only in staging mode', async () => {
  const localOrigin = 'http://127.0.0.1:7357';
  const env = key => key === 'APP_ALLOWED_ORIGINS' ? localOrigin : undefined;
  const preflight = () => new Request('http://127.0.0.1:8000/plant-library', {
    method: 'OPTIONS', headers: { origin: localOrigin },
  });
  const staging = createPlantLibraryBackend(env, undefined, { staging: true });
  const response = await staging(preflight());
  assert.equal(response.status, 204);
  assert.equal(response.headers.get('access-control-allow-origin'), localOrigin);
  assert.equal((await createPlantLibraryBackend(env)(preflight())).status, 503);
});

test('staging refuses the catalogue query if the database identity or RLS check fails', async () => {
  const statements = [];
  const backend = createPlantLibraryBackend(stagingEnv(stagingUrl), async () => (uri) => {
    assert.equal(uri, stagingUrl);
    return { begin: async (mode, work) => {
      assert.equal(mode, 'read only');
      return work({ unsafe: async (statement) => {
        statements.push(statement);
        return [{ allowed: false }];
      } });
    } };
  }, { staging: true });
  assert.equal((await backend(request())).status, 503);
  assert.ok(statements.some(statement => statement.includes('row_security_active')));
  assert.ok(!statements.includes(catalogueSelect));
});

test('bundled CA matches the reviewed Supabase certificate and is currently valid', () => {
  const certificate = new X509Certificate(SUPABASE_ROOT_CA);
  assert.equal(certificate.fingerprint256,
    '80:70:25:AD:50:D4:ED:21:9D:2C:9C:7D:29:9C:00:4F:82:4E:B0:0C:F7:F6:5A:FE:F6:07:D0:7B:72:E6:CA:FA');
  assert.equal(certificate.ca, true);
  assert.equal(certificate.verify(certificate.publicKey), true);
  assert.ok(Date.parse(certificate.validFrom) <= Date.now());
  assert.ok(Date.now() < Date.parse(certificate.validTo), 'Review and replace the expired CA');
});

test('lazy driver uses bound SQL, verified TLS, one connection and a read-only transaction', async () => {
  let loads = 0;
  const calls = [];
  const handler = createPlantLibraryBackend(get(), async () => {
    loads++;
    return (connection, options) => {
      assert.equal(connection, url);
      assert.deepEqual(options.ssl, { ca: SUPABASE_ROOT_CA, rejectUnauthorized: true });
      assert.equal(options.max, 1);
      assert.equal(options.prepare, false);
      assert.equal(options.connect_timeout, 5);
      assert.equal(options.idle_timeout, 20);
      assert.equal(options.max_lifetime, 60);
      return { begin: async (mode, work) => {
        assert.equal(mode, 'read only');
        return work({ unsafe: async (statement, values) => {
          calls.push([statement, values]);
          return statement === catalogueSelect ? page : [];
        } });
      } };
    };
  });
  assert.equal(loads, 0);
  const query = "%_ '); synthetic SQL-looking input --";
  const response = await handler(request({ query }));
  assert.equal(response.status, 200);
  assert.deepEqual((await response.json()).data.plants, []);
  assert.equal(loads, 1);
  assert.deepEqual(calls, [["SET LOCAL statement_timeout = '5s'", undefined],
    [catalogueSelect, [query, null, null, 20, 0]]]);
  assert.equal(catalogueSelect.includes(query), false);
});

test('preflight, invalid input, wrong origins and methods do not load a driver', async () => {
  let loads = 0;
  const handler = createPlantLibraryBackend(get(), async () => { loads++; throw new Error('unexpected'); });
  const cases = [
    [new Request('https://example.invalid', { method: 'OPTIONS', headers: { origin } }), 204],
    [request({ limit: 51 }), 400],
    [request({ owner_id: 'synthetic-other-user' }), 400],
    [request({}, { headers: { origin: 'https://other.invalid', 'content-type': 'application/json' } }), 403],
    [new Request('https://example.invalid', { headers: { origin } }), 405],
  ];
  for (const [req, status] of cases) assert.equal((await handler(req)).status, status);
  assert.equal(loads, 0);
});

test('missing, wrong-project and override-bearing URLs fail before driver import', async () => {
  let loads = 0;
  const invalid = ['', 'not a URL', url.replace('postgresql:', 'https:'),
    url.replace('.kugffyrzcegwykinenjs:', '.another-project:'),
    url.replace('aws-0-test.pooler.supabase.com', 'untrusted.invalid'),
    url + '?sslmode=disable', url + '#fragment', url.replace(':6543/', ':1234/'),
    url.replace('/postgres', '/other_database'), url.replace(':synthetic@', ':@')];
  for (const value of invalid) {
    const handler = createPlantLibraryBackend(get(value), async () => { loads++; });
    const response = await handler(request());
    assert.equal(response.status, 503);
    assert.deepEqual(await response.json(), { error: 'catalogue_unavailable' });
  }
  assert.equal(loads, 0);
});

test('concurrent valid requests share initialization but have separate read transactions', async () => {
  let loads = 0, connections = 0, transactions = 0;
  const handler = createPlantLibraryBackend(get(), async () => {
    loads++;
    await Promise.resolve();
    return () => { connections++; return { begin: async (_, work) => {
      transactions++;
      return work({ unsafe: async (sql) => sql === catalogueSelect ? page : [] });
    } }; };
  });
  const responses = await Promise.all([handler(request()), handler(request())]);
  assert.deepEqual(responses.map(r => r.status), [200, 200]);
  assert.deepEqual([loads, connections, transactions], [1, 1, 2]);
});

test('failed driver initialization can retry on the next request', async () => {
  let loads = 0;
  const handler = createPlantLibraryBackend(get(), async () => {
    if (++loads === 1) throw new Error('synthetic private import failure');
    return () => ({ begin: async (_, work) => work({ unsafe: async (sql) => sql === catalogueSelect ? page : [] }) });
  });
  assert.equal((await handler(request())).status, 503);
  assert.equal((await handler(request())).status, 200);
  assert.equal(loads, 2);
});

test('transaction, deadline and SELECT errors are safe failures, never empty success', async () => {
  for (const where of ['begin', 'deadline', 'select']) {
    let selected = false;
    const fail = () => { throw new Error(`synthetic password ${url}`); };
    const handler = createPlantLibraryBackend(get(), async () => () => ({ begin: async (_, work) => {
      if (where === 'begin') fail();
      return work({ unsafe: async (sql) => {
        if (sql === catalogueSelect) { selected = true; if (where === 'select') fail(); return page; }
        if (where === 'deadline') fail();
        return [];
      } });
    } }));
    const response = await handler(request());
    assert.equal(response.status, 503);
    assert.equal(response.headers.get('cache-control'), 'no-store');
    assert.deepEqual(await response.json(), { error: 'catalogue_unavailable' });
    if (where !== 'select') assert.equal(selected, false);
  }
});

test('direct project database URLs are accepted without reading auth credentials', async () => {
  const names = [];
  const handler = createPlantLibraryBackend((name) => {
    names.push(name);
    return get('postgresql://test:synthetic@db.kugffyrzcegwykinenjs.supabase.co:5432/postgres')(name);
  }, async () => () => ({ begin: async (_, work) => work({ unsafe: async (sql) => sql === catalogueSelect ? page : [] }) }));
  assert.equal((await handler(request())).status, 200);
  assert.ok(names.every(name => ['APP_ALLOWED_ORIGINS', 'PLANT_LIBRARY_DATABASE_URL'].includes(name)));
});
