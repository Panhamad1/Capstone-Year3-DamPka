import assert from 'node:assert/strict';
import { test } from 'node:test';
import { stagingCareReader } from '../functions/dampka-api/staging_care_reader.ts';

const id = 'f0000000-0000-4000-8000-000000000001';
const args = { p_action: 'gardens.get', p_garden_entry_id: id, p_token_hash: 'hash' };
const config = { supabaseUrl: 'https://staging.invalid', serviceKey: 'sb_secret_test', allowedOrigins: '' };

test('private reader returns only copied items, preserves empty plans and orders by saved rows', async () => {
  for (const tasks of [[], [{ garden_task_id: id, item_type: 'Start step', description: 'Saved copy',
    reminder_enabled: false, is_done: false, private_extra: 'omit' }]]) {
    let calls = 0;
    const read = stagingCareReader(config, async () => { calls++; return { entry: { garden_entry_id: id } }; },
      async (url, options) => {
        assert.equal(url.searchParams.get('garden_entry_id'), `eq.${id}`);
        assert.equal(url.searchParams.get('order'), 'sort_order.asc,garden_task_id.asc');
        assert.equal(options.headers.apikey, config.serviceKey);
        assert.equal(options.headers.Authorization, undefined);
        return Response.json(tasks);
      });
    const result = await read('app_session_action', args);
    assert.equal(calls, 2);
    assert.equal(result.tasks.length, tasks.length);
    assert.equal(result.tasks[0]?.private_extra, undefined);
  }
});

test('invalid, expired and cross-user requests never read tasks', async () => {
  for (const error of ['invalid_session', 'not_found']) {
    const read = stagingCareReader(config, async () => ({ error }), () => assert.fail('private read'));
    assert.deepEqual(await read('app_session_action', args), { error });
  }
});

test('revocation during a task read withholds private data; database errors fail closed', async () => {
  let count = 0;
  const read = stagingCareReader(config, async () => ++count === 1
    ? { entry: { garden_entry_id: id } } : { error: 'invalid_session' }, async () => Response.json([]));
  assert.deepEqual(await read('app_session_action', args), { error: 'invalid_session' });
  const failed = stagingCareReader(config, async () => ({ entry: { garden_entry_id: id } }),
    async () => new Response('private details', { status: 500 }));
  await assert.rejects(failed('app_session_action', args), { code: 'database_unavailable' });
});
