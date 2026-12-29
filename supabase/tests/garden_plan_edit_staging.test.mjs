import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { test } from 'node:test';
import { PGlite } from '../../build/catalogue-sql-test/node_modules/@electric-sql/pglite/dist/index.js';
import { apiHandler } from '../functions/dampka-api/handler.ts';
import { sha256 } from '../functions/_shared/crypto.ts';

test('atomic private plan editing preserves catalogue, sibling copies and all task metadata', async t => {
  const db = new PGlite();
  t.after(() => db.close());
  await db.exec('CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role BYPASSRLS');
  for (const path of ['drafts/catalogue_staging_fixture.sql', 'drafts/catalogue_reader.sql',
    'drafts/catalogue_details_staging.sql', 'drafts/catalogue_details_staging_fixture.sql',
    'drafts/garden_ownership_staging.sql', 'migrations/20261128202412_telegram_session_security.sql',
    'drafts/garden_create_staging.sql', 'drafts/garden_plan_edit_staging.sql',
    'drafts/garden_plan_membership_staging.sql', 'tests/session_database.sql']) {
    await db.exec(await readFile(new URL(`../${path}`, import.meta.url), 'utf8'));
  }
  const token = 'a'.repeat(64), other = 'b'.repeat(64);
  const op = n => `f0000000-0000-4000-8000-${String(n).padStart(12, '0')}`;
  await db.exec('SET ROLE service_role');
  for (const [i, hash] of [token, other].entries()) {
    await db.query(`SELECT public.issue_telegram_session($1,'Synthetic edit test',$2,$3,
      floor(extract(epoch FROM clock_timestamp()))::bigint)`, [String(9107199254740001n+BigInt(i)), String(i+1).repeat(64), hash]);
  }
  async function create(hash, n, plant) {
    return (await db.query(`SELECT public.create_garden_entry($1,$2,$3,'2026-12-16') AS r`,
      [hash,op(n),plant])).rows[0].r.garden_entry_id;
  }
  const a = await create(token,1,'A'), sibling = await create(token,2,'A'), d = await create(other,1,'D');
  const rows = async entry => (await db.query('SELECT * FROM public.garden_tasks WHERE garden_entry_id=$1 ORDER BY garden_task_id',[entry])).rows;
  const original = await rows(a), siblingBefore = await rows(sibling);
  const catalogue = async () => {
    await db.exec('RESET ROLE');
    const result = (await db.query('SELECT * FROM public.plant_care_templates ORDER BY template_item_id')).rows;
    await db.exec('SET ROLE service_role');
    return result;
  };
  const sourceBefore = await catalogue();
  const shape = tasks => tasks.map(t => ({ garden_task_id:t.garden_task_id,description:t.description }));
  const expected = shape(original), next = expected.map((r,i) => ({...r,description:`My independent copy ${i}`}));
  async function edit(hash, n, entry=a, base=expected, tasks=next) {
    return (await db.query('SELECT public.edit_garden_plan($1,$2,$3,$4,$5) AS r',
      [hash,op(n),entry,JSON.stringify(base),JSON.stringify(tasks)])).rows[0].r;
  }
  assert.deepEqual(await edit(other,10),{error:'not_found'});
  assert.deepEqual(await edit('c'.repeat(64),10),{error:'invalid_session'});
  assert.deepEqual(await edit(token,10,a,expected,[{...next[0],reminder_enabled:true},next[1]]),{error:'invalid_request'});
  assert.deepEqual(await edit(token,10,a,expected,[next[0],next[0]]),{error:'invalid_request'});
  assert.deepEqual(await edit(token,10,a,expected,[{...next[0],description:' '},next[1]]),{error:'invalid_request'});
  assert.deepEqual(await edit(token,10,a,[expected[0]], [next[0]]),{error:'plan_conflict'});
  assert.deepEqual(await edit(token,10),{success:true,garden_entry_id:a});
  assert.deepEqual(await edit(token,10),{success:true,garden_entry_id:a});
  assert.deepEqual(await edit(token,10,a,expected,expected),{error:'operation_conflict'});
  assert.deepEqual(await edit(token,11),{error:'plan_conflict'});
  const after = await rows(a);
  assert.deepEqual(shape(after),next);
  const metadata = rs => rs.map(({description,updated_at,...r}) => r);
  assert.deepEqual(metadata(after),metadata(original));
  assert.deepEqual(await rows(sibling),siblingBefore);
  assert.deepEqual(await rows(d),[]);
  assert.deepEqual(await catalogue(),sourceBefore);
  // Retrying an old successful operation cannot overwrite a later edit.
  const newer = next.map(r => ({...r,description:r.description+' newer'}));
  assert.equal((await edit(token,12,a,next,newer)).success,true);
  assert.equal((await edit(token,10)).success,true);
  assert.deepEqual(shape(await rows(a)),newer);
  // Add/remove is scoped to this exact plan; new rows never inherit catalogue links or schedules.
  const personalId = op(900), mixed = [newer[1], {garden_task_id:personalId,description:'My new personal task'}];
  assert.equal((await edit(token,20,a,newer,mixed)).success,true);
  assert.equal((await edit(token,20,a,newer,mixed)).success,true);
  assert.deepEqual(shape(await rows(a)).sort((x,y)=>x.garden_task_id.localeCompare(y.garden_task_id)),
    [...mixed].sort((x,y)=>x.garden_task_id.localeCompare(y.garden_task_id)));
  const personal = (await rows(a)).find(row=>row.garden_task_id===personalId);
  assert.equal(personal.source_template_item_id,null);
  assert.equal(personal.item_type,'Care task');
  assert.equal(personal.care_task,'Other');
  assert.equal(personal.reminder_enabled,false);
  assert.equal(personal.interval_days,null);
  assert.equal(personal.is_done,false);
  assert.equal(personal.next_due_at,null);
  assert.equal((await edit(token,21,a,mixed,[])).success,true);
  assert.equal((await edit(token,20,a,newer,mixed)).success,true);
  assert.deepEqual(await rows(a),[]); // An old successful add cannot resurrect a removed task.
  assert.deepEqual(await edit(token,22,a,[],[{garden_task_id:siblingBefore[0].garden_task_id,description:'Hijack'}]),{error:'plan_conflict'});
  const addedOnly = [{garden_task_id:op(901),description:'Added after empty'}];
  assert.equal((await edit(token,23,a,[],addedOnly)).success,true);
  assert.deepEqual(await edit(other,24,a,addedOnly,[]),{error:'not_found'});
  assert.deepEqual(await edit(token,25,a,newer,[]),{error:'plan_conflict'});
  assert.deepEqual(await rows(sibling),siblingBefore);
  assert.deepEqual(await rows(d),[]);
  assert.deepEqual(await catalogue(),sourceBefore);
  // A receipt failure rolls back every description, even after UPDATE ran.
  await db.exec(`RESET ROLE; CREATE FUNCTION private.fail_plan_receipt() RETURNS trigger LANGUAGE plpgsql AS $$
    BEGIN RAISE EXCEPTION 'Synthetic failure'; END $$;
    CREATE TRIGGER fail_plan_receipt BEFORE INSERT ON private.garden_plan_requests
    FOR EACH ROW EXECUTE FUNCTION private.fail_plan_receipt(); SET ROLE service_role`);
  await assert.rejects(edit(token,13,a,addedOnly,expected),{code:'P0001'});
  assert.deepEqual(shape(await rows(a)),addedOnly);
  await db.exec('RESET ROLE');
  for (const role of ['anon','authenticated','dampka_catalogue_reader']) {
    await db.exec(`SET ROLE ${role}`);
    await assert.rejects(edit(token,14),{code:'42501'});
    await assert.rejects(db.query('UPDATE public.garden_tasks SET description=$1',['spoof']),{code:'42501'});
    await db.exec('RESET ROLE');
  }
  await db.exec('SET ROLE service_role');
  await db.query("SELECT public.app_session_action($1,'session.logout_all',NULL)",[token]);
  assert.deepEqual(await edit(token,10),{error:'invalid_session'});
  await db.exec('RESET ROLE');
  assert.deepEqual(await catalogue(),sourceBefore);
});

test('HTTP plan editing is staging-only, allowlisted and hashes the opaque session', async () => {
  const id = 'f0000000-0000-4000-8000-000000000001';
  const token = 'a'.repeat(43), config = {allowedOrigins:'https://dampka.netlify.app'};
  const body = {action:'gardens.plan.save',operation_id:id,garden_entry_id:id,
    expected_tasks:[{garden_task_id:id,description:'Old'}],tasks:[{garden_task_id:id,description:'New'}]};
  const request = b => new Request('http://127.0.0.1:8001/dampka-api',{method:'POST',
    headers:{Origin:config.allowedOrigins,Authorization:`Bearer ${token}`,'Content-Type':'application/json'},body:JSON.stringify(b)});
  const unexpected = () => assert.fail('unexpected RPC');
  assert.equal((await apiHandler(config,unexpected)(request(body))).status,400);
  const handler = apiHandler(config,async(name,args) => {
    assert.equal(name,'edit_garden_plan');
    assert.equal(args.p_token_hash,await sha256(token));
    assert.deepEqual(args.p_tasks,body.tasks);
    return {success:true,garden_entry_id:id,private_extra:'omit'};
  },{staging:true});
  assert.deepEqual(await (await handler(request(body))).json(),{success:true,garden_entry_id:id});
  for (const tasks of [[], [...body.tasks, {garden_task_id:'f0000000-0000-4000-8000-000000000002',description:'Personal addition'}]]) {
    const membership=apiHandler(config,async(name,args)=>{
      assert.equal(name,'edit_garden_plan'); assert.deepEqual(args.p_tasks,tasks);
      return {success:true,garden_entry_id:id};
    },{staging:true});
    assert.equal((await membership(request({...body,tasks}))).status,200);
  }
  for (const changes of [{user_id:id},{tasks:[{...body.tasks[0],source_template_item_id:1}]},
    {tasks:[{...body.tasks[0],description:'x'.repeat(2001)}]}, {expected_tasks:null}]) {
    assert.equal((await apiHandler(config,unexpected,{staging:true})(request({...body,...changes}))).status,400);
  }
  for (const [error,status] of [['invalid_session',401],['not_found',404],['plan_conflict',409],['operation_conflict',409],['internal',503]]) {
    assert.equal((await apiHandler(config,async()=>({error}),{staging:true})(request(body))).status,status);
  }
});
