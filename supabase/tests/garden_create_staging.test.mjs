import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { test } from 'node:test';
import { PGlite } from '../../build/catalogue-sql-test/node_modules/@electric-sql/pglite/dist/index.js';

test('two synthetic users can save only eligible plants and see only their own gardens', async (t) => {
  const db = new PGlite();
  t.after(() => db.close());
  const sql = (path) => readFile(new URL(`../${path}`, import.meta.url), 'utf8');
  const ownership = await sql('drafts/garden_ownership_staging.sql');
  await db.exec('CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role BYPASSRLS');
  for (const path of [
    'drafts/catalogue_staging_fixture.sql', 'drafts/catalogue_reader.sql',
    'drafts/catalogue_details_staging.sql', 'drafts/catalogue_details_staging_fixture.sql',
  ]) await db.exec(await sql(path));

  await db.exec("INSERT INTO public.garden_entries (id) VALUES ('unexpected')");
  await assert.rejects(db.exec(ownership), { code: 'P0001' });
  await db.exec("ROLLBACK; DELETE FROM public.garden_entries WHERE id = 'unexpected'");
  await db.exec(ownership);
  await db.exec(await sql('migrations/20261128202412_telegram_session_security.sql'));
  await db.exec(await sql('drafts/garden_create_staging.sql'));
  await db.exec(await sql('tests/session_database.sql'));
  t.diagnostic(`PostgreSQL ${(await db.query('SHOW server_version')).rows[0].server_version}`);

  const session = (char) => char.repeat(64);
  const operation = (n) => `f0000000-0000-4000-8000-${String(n).padStart(12, '0')}`;
  const addSql = 'SELECT public.create_garden_entry($1, $2, $3, $4, $5, $6, $7, $8) AS result';
  async function add(token, n, plant, { nickname = null, stage = null, days = null, conditions = {} } = {}) {
    const { rows: [{ result }] } = await db.query(addSql, [session(token), operation(n), plant,
      '2026-12-16', nickname, stage, days, JSON.stringify(conditions)]);
    return result;
  }
  async function gardenAction(token, action, id = null) {
    return (await db.query('SELECT public.app_session_action($1, $2, $3) AS result',
      [session(token), action, id])).rows[0].result;
  }

  for (const role of ['anon', 'authenticated', 'dampka_catalogue_reader']) {
    await db.exec(`SET ROLE ${role}`);
    await assert.rejects(add('a', 1, 'A'), { code: '42501' });
    for (const table of ['app_users', 'app_sessions', 'garden_entries', 'garden_settings', 'garden_tasks']) {
      await assert.rejects(db.query(`SELECT * FROM public.${table}`), { code: '42501' });
    }
    await assert.rejects(db.query('SELECT * FROM private.garden_create_requests'), { code: '42501' });
    await assert.rejects(db.query("INSERT INTO public.garden_entries (plant_id) VALUES ('A')"), { code: '42501' });
    await db.exec('RESET ROLE');
  }

  await db.exec('SET ROLE service_role');
  const users = [];
  for (const [index, key] of ['a', 'b'].entries()) {
    const { rows: [{ result }] } = await db.query(`SELECT public.issue_telegram_session(
      $1, 'Synthetic local user', $2, $3, floor(extract(epoch FROM clock_timestamp()))::bigint) AS result`,
    [(9107199254740001n + BigInt(index)).toString(), session(String(index + 1)), session(key)]);
    assert.match(result.user_id, /^[0-9a-f-]{36}$/);
    users.push(result.user_id);
  }
  assert.notEqual(users[0], users[1]);

  const setup = { nickname: 'First copy', stage: 'YOUNG', days: 4, conditions: { growing_place: 'Balcony' } };
  assert.deepEqual(await add('f', 1, 'A', setup), { error: 'invalid_session' });
  const a = await add('a', 1, 'A', setup);
  assert.match(a.garden_entry_id, /^[0-9a-f-]{36}$/);
  assert.deepEqual(await add('a', 1, 'A', setup), a);
  assert.deepEqual(await add('a', 1, 'A', { ...setup, nickname: 'Changed' }), { error: 'operation_conflict' });
  assert.deepEqual(await add('a', 2, 'B'), { error: 'plant_not_found' });
  assert.deepEqual(await add('a', 3, 'C'), { error: 'plant_not_found' });
  assert.deepEqual(await add('a', 4, 'A', { stage: 'FLOWER_HARVEST' }), { error: 'invalid_stage' });
  assert.deepEqual(await add('a', 4, 'D', { stage: 'YOUNG' }), { error: 'invalid_stage' });
  assert.deepEqual(await add('a', 4, 'A', { days: 0 }), { error: 'invalid_request' });
  assert.deepEqual(await add('a', 4, 'A', { conditions: { user_id: users[1] } }), { error: 'invalid_request' });

  // Same operation ID on a second account must not reveal or overwrite A's receipt.
  const d = await add('b', 1, 'D');
  assert.match(d.garden_entry_id, /^[0-9a-f-]{36}$/);
  assert.notEqual(a.garden_entry_id, d.garden_entry_id);
  assert.deepEqual(await add('b', 1, 'D'), d);
  assert.deepEqual(await gardenAction('a', 'gardens.get', d.garden_entry_id), { error: 'not_found' });
  assert.deepEqual(await gardenAction('b', 'gardens.get', a.garden_entry_id), { error: 'not_found' });
  assert.equal((await gardenAction('a', 'gardens.get', a.garden_entry_id)).entry.garden_entry_id, a.garden_entry_id);
  assert.deepEqual((await gardenAction('a', 'gardens.list')).entries.map(e => e.garden_entry_id), [a.garden_entry_id]);
  assert.deepEqual((await gardenAction('b', 'gardens.list')).entries.map(e => e.garden_entry_id), [d.garden_entry_id]);

  const copies = `SELECT source_template_item_id::text AS source, description, reminder_enabled,
    is_done, interval_days, next_due_at FROM public.garden_tasks WHERE garden_entry_id = $1 ORDER BY sort_order`;
  const { rows: tasks } = await db.query(copies, [a.garden_entry_id]);
  assert.deepEqual(tasks, [1, 2].map(id => ({ source: String(id), description: `Synthetic test item A${id}`,
    reminder_enabled: false, is_done: false, interval_days: null, next_due_at: null })));
  assert.deepEqual((await db.query(copies, [d.garden_entry_id])).rows, []);
  const settings = 'SELECT stage_id, growing_place, custom_soil_check_days FROM public.garden_settings WHERE garden_entry_id = $1';
  assert.deepEqual((await db.query(settings, [a.garden_entry_id])).rows, [
    { stage_id: 'YOUNG', growing_place: 'Balcony', custom_soil_check_days: 4 },
  ]);
  assert.deepEqual((await db.query(settings, [d.garden_entry_id])).rows, [
    { stage_id: null, growing_place: null, custom_soil_check_days: null },
  ]);
  await gardenAction('a', 'session.logout_all');
  assert.deepEqual(await add('a', 1, 'A', setup), { error: 'invalid_session' });
  await db.exec('RESET ROLE');
  await db.query(`INSERT INTO public.app_sessions (user_id, token_hash, created_at, expires_at)
    VALUES ($1, $2, now() - interval '2 days', now() - interval '1 day')`, [users[0], session('e')]);
  await db.exec('SET ROLE service_role');
  assert.deepEqual(await add('e', 5, 'A'), { error: 'invalid_session' });
  await db.exec('RESET ROLE');

  await db.exec(`CREATE FUNCTION private.fail_garden_receipt() RETURNS trigger LANGUAGE plpgsql AS $$
    BEGIN RAISE EXCEPTION 'Synthetic receipt failure'; END $$;
    CREATE TRIGGER fail_garden_receipt BEFORE INSERT ON private.garden_create_requests
    FOR EACH ROW EXECUTE FUNCTION private.fail_garden_receipt()`);
  await db.exec('SET ROLE service_role');
  await assert.rejects(add('b', 5, 'A'), { code: 'P0001' });
  await db.exec('RESET ROLE');
  const { rows: [counts] } = await db.query(`SELECT
    (SELECT count(*)::int FROM public.garden_entries) AS entries,
    (SELECT count(*)::int FROM public.garden_settings) AS settings,
    (SELECT count(*)::int FROM public.garden_tasks) AS tasks,
    (SELECT count(*)::int FROM private.garden_create_requests) AS receipts`);
  assert.deepEqual(counts, { entries: 2, settings: 2, tasks: 2, receipts: 2 });

  // A copy remains independent when its catalogue source text changes in the fixture.
  await db.exec("UPDATE public.plant_care_templates SET description = 'Synthetic source edited' WHERE template_item_id = 1");
  assert.deepEqual((await db.query(copies, [a.garden_entry_id])).rows, tasks);
});
