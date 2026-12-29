import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { test } from 'node:test';
import { PGlite } from '../../build/catalogue-sql-test/node_modules/@electric-sql/pglite/dist/index.js';
import { catalogueProductionSelect } from '../functions/plant-library/reader.ts';

test('staging care and stage drafts expose only eligible catalogue detail columns and rows', async (t) => {
  const db = new PGlite();
  t.after(() => db.close());
  const drafts = new Map();
  for (const name of [
    'catalogue_staging_fixture', 'catalogue_reader',
    'catalogue_details_staging', 'catalogue_details_staging_fixture',
  ]) {
    drafts.set(name, await readFile(new URL(`../drafts/${name}.sql`, import.meta.url), 'utf8'));
  }
  t.diagnostic((await db.query('SHOW server_version')).rows[0].server_version);
  await db.exec('CREATE ROLE anon NOLOGIN; CREATE ROLE authenticated NOLOGIN;');
  await db.exec(drafts.get('catalogue_staging_fixture'));
  await db.exec(drafts.get('catalogue_reader'));
  await db.exec("UPDATE public.plants SET common_name = 'Other catalogue' WHERE plant_id = 'A'");
  await assert.rejects(db.exec(drafts.get('catalogue_details_staging')), { code: 'P0001' });
  await db.exec('ROLLBACK');
  assert.equal((await db.query("SELECT to_regclass('public.growth_stages') AS name")).rows[0].name, null);
  await db.exec("UPDATE public.plants SET common_name = 'Synthetic A' WHERE plant_id = 'A'");
  await db.exec(drafts.get('catalogue_details_staging'));
  await db.exec(drafts.get('catalogue_details_staging_fixture'));
  await assert.rejects(db.exec(drafts.get('catalogue_details_staging_fixture')), { code: '23505' });
  await db.exec('ROLLBACK');

  await db.exec(await readFile(new URL('../drafts/catalogue_photos_staging.sql', import.meta.url), 'utf8'));
  await db.exec('SET ROLE dampka_catalogue_reader');
  const gallery = await db.query(catalogueProductionSelect, ['', null, null, 20, 0]);
  assert.equal(gallery.rows[0].total_matches, '0', 'test fixtures must stay out of hosted pages');
  const { rows: [rls] } = await db.query(`SELECT
    row_security_active('public.plant_care_templates') AS care,
    row_security_active('public.plant_growth_stage_care') AS mapping,
    row_security_active('public.growth_stages') AS stage`);
  assert.deepEqual(rls, { care: true, mapping: true, stage: true });

  assert.deepEqual((await db.query(`SELECT plant_id, sequence, description
    FROM public.plant_care_templates ORDER BY plant_id, sequence, template_item_id`)).rows, [
    { plant_id: 'A', sequence: 1, description: 'Synthetic test item A1' },
    { plant_id: 'A', sequence: 2, description: 'Synthetic test item A2' },
  ]);
  assert.deepEqual((await db.query(`SELECT c.plant_id, s.stage_id, s.stage_name
    FROM public.plant_growth_stage_care c JOIN public.growth_stages s USING (stage_id)
    ORDER BY c.plant_id, s.sort_order`)).rows, [
    { plant_id: 'A', stage_id: 'YOUNG', stage_name: 'Young' },
    { plant_id: 'A', stage_id: 'ACTIVE', stage_name: 'Active growth' },
  ]);
  assert.deepEqual((await db.query('SELECT stage_id FROM public.growth_stages ORDER BY sort_order')).rows,
    [{ stage_id: 'YOUNG' }, { stage_id: 'ACTIVE' }]);

  for (const sql of [
    'SELECT approved_interval_days, research_notes FROM public.plant_care_templates',
    'SELECT water_or_inspection_stage_guidance FROM public.plant_growth_stage_care',
    'SELECT draft_stage_check_days FROM public.plant_growth_stage_care',
    'SELECT description FROM public.growth_stages',
    "UPDATE public.plant_care_templates SET description = 'changed'",
    'DELETE FROM public.plant_growth_stage_care',
    'SELECT * FROM public.garden_entries',
  ]) {
    await assert.rejects(db.exec(sql), { code: '42501' }, sql);
  }
  await db.exec('RESET ROLE');
  for (const role of ['anon', 'authenticated']) {
    await db.exec(`SET ROLE ${role}`);
    for (const table of ['plant_care_templates', 'growth_stages', 'plant_growth_stage_care']) {
      await assert.rejects(db.query(`SELECT count(*) FROM public.${table}`), { code: '42501' });
    }
    await db.exec('RESET ROLE');
  }
});
