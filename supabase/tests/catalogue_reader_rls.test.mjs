import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { test } from 'node:test';
import { PGlite } from '../../build/catalogue-sql-test/node_modules/@electric-sql/pglite/dist/index.js';
import { catalogueSelect, createPlantLibraryReader } from '../functions/plant-library/reader.ts';
import { plantLibraryHandler } from '../functions/plant-library/handler.ts';

test('catalogue role enforces publication, column and private-data boundaries', async (t) => {
  const db = new PGlite();
  t.after(() => db.close());
  await db.exec('CREATE ROLE anon NOLOGIN; CREATE ROLE authenticated NOLOGIN;');
  await db.exec(await readFile(new URL('../drafts/catalogue_staging_fixture.sql', import.meta.url), 'utf8'));
  await db.exec(await readFile(new URL('../drafts/catalogue_reader.sql', import.meta.url), 'utf8'));
  await db.exec(await readFile(new URL('../drafts/catalogue_details_staging.sql', import.meta.url), 'utf8'));
  await db.exec(await readFile(new URL('../drafts/catalogue_details_staging_fixture.sql', import.meta.url), 'utf8'));
  t.diagnostic((await db.query('SHOW server_version')).rows[0].server_version);

  const role = 'dampka_catalogue_reader';
  const attrs = await db.query(`SELECT rolcanlogin, rolinherit, rolsuper, rolcreaterole,
    rolcreatedb, rolreplication, rolbypassrls,
    EXISTS (SELECT 1 FROM pg_auth_members WHERE member = oid) AS has_membership
    FROM pg_roles WHERE rolname = $1`, [role]);
  assert.equal(attrs.rows.length, 1);
  assert.ok(Object.values(attrs.rows[0]).every(value => value === false));
  await db.exec('SET ROLE dampka_catalogue_reader');
  const rls = await db.query("SELECT row_security_active('public.plants') AS plants, row_security_active('public.plant_photos') AS photos");
  assert.deepEqual(rls.rows, [{ plants: true, photos: true }]);

  // Direct reads without filters prove the policies enforce these restrictions.
  assert.deepEqual((await db.query('SELECT plant_id FROM public.plants ORDER BY plant_id')).rows,
    [{ plant_id: 'A' }, { plant_id: 'D' }]);
  assert.deepEqual((await db.query('SELECT photo_id::text AS id FROM public.plant_photos')).rows, [{ id: '1' }]);
  const { rows: [page] } = await db.query(catalogueSelect, ['', null, null, 20, 0]);
  assert.equal(page.catalogue_available, true);
  assert.equal(page.total_matches, '2');
  assert.deepEqual(page.plants.map(p => [p.plant_id, p.reference_photo?.photo_id ?? null]), [['A', '1'], ['D', null]]);

  const details = plantLibraryHandler({ allowedOrigins: 'https://example.invalid', enableDetails: true },
    createPlantLibraryReader(async (sql, args) => (await db.query(sql, [...args])).rows));
  for (const [plantId, expected] of [['A', 200], ['D', 200], ['B', 404], ['C', 404], ['Z', 404], ['A/D', 400]]) {
    const response = await details(new Request('https://example.invalid/plant-library', {
      method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ action: 'detail', plant_id: plantId }),
    }));
    const body = await response.json();
    assert.equal(response.status, expected);
    if (expected === 200) {
      assert.deepEqual(body.data.plants.map(plant => plant.plant_id), [plantId]);
      assert.deepEqual(body.data.care_items, plantId === 'A' ? [
        { item_type: 'Start step', description: 'Synthetic test item A1' },
        { item_type: 'Milestone', description: 'Synthetic test item A2' },
      ] : []);
      assert.deepEqual(body.data.growth_stage_ids, plantId === 'A' ? ['YOUNG', 'ACTIVE'] : []);
    }
    if (expected === 404) assert.deepEqual(body, { error: 'plant_not_found' });
  }

  for (const statement of [
    'SELECT * FROM public.plants',
    'SELECT review_notes FROM public.plant_photos',
    'SELECT * FROM public.app_sessions',
    'SELECT * FROM public.garden_entries',
    'SELECT * FROM public.garden_photos',
    'UPDATE public.plants SET is_published = true',
    'INSERT INTO public.plants (plant_id) VALUES (\'X\')',
    'DELETE FROM public.plant_photos',
    'CREATE TABLE public.unexpected (id int)',
    'SELECT public.app_session_action(NULL, NULL, NULL)',
  ]) {
    await assert.rejects(db.exec(statement), { code: '42501' }, statement);
  }
  await db.exec('RESET ROLE');
  for (const clientRole of ['anon', 'authenticated']) {
    await db.exec(`SET ROLE ${clientRole}`);
    await assert.rejects(db.query('SELECT plant_id FROM public.plants'), { code: '42501' });
    await assert.rejects(db.query('SELECT photo_id FROM public.plant_photos'), { code: '42501' });
    await db.exec('RESET ROLE');
  }

  await db.exec('DROP TABLE public.plant_growth_stage_care, public.growth_stages, public.plant_care_templates');
  await db.exec(await readFile(new URL('../drafts/catalogue_reader_rollback.sql', import.meta.url), 'utf8'));
  assert.deepEqual((await db.query('SELECT rolname FROM pg_roles WHERE rolname = $1', [role])).rows, []);
  assert.deepEqual((await db.query(`
    SELECT relname, relrowsecurity FROM pg_class
    WHERE oid IN ('public.plants'::regclass, 'public.plant_photos'::regclass)
    ORDER BY relname
  `)).rows, [{ relname: 'plant_photos', relrowsecurity: true }, { relname: 'plants', relrowsecurity: true }]);
  assert.deepEqual((await db.query(`
    SELECT policyname FROM pg_policies WHERE schemaname = 'public'
      AND policyname IN ('catalogue_reader_plants_select', 'catalogue_reader_primary_photos_select')
  `)).rows, []);
  assert.equal((await db.query('SELECT count(*)::int AS count FROM public.plants')).rows[0].count, 4);
  assert.equal((await db.query('SELECT count(*)::int AS count FROM public.plant_photos')).rows[0].count, 8);
});
