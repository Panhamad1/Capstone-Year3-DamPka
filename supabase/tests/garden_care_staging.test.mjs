import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { test } from 'node:test';
import { PGlite } from '../../build/catalogue-sql-test/node_modules/@electric-sql/pglite/dist/index.js';
import { apiHandler } from '../functions/dampka-api/handler.ts';
import { sha256 } from '../functions/_shared/crypto.ts';

test('private care workspace: schedules, logs, notes, completion and stop/resume are atomic and owner scoped', async t => {
  const db = new PGlite(); t.after(()=>db.close());
  await db.exec('CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role BYPASSRLS');
  for (const path of ['drafts/catalogue_staging_fixture.sql','drafts/catalogue_reader.sql',
    'drafts/catalogue_details_staging.sql','drafts/catalogue_details_staging_fixture.sql',
    'drafts/garden_ownership_staging.sql','migrations/20261128202412_telegram_session_security.sql',
    'drafts/garden_create_staging.sql','drafts/garden_plan_edit_staging.sql','drafts/garden_plan_membership_staging.sql',
    'drafts/garden_care_staging.sql','drafts/garden_management_staging.sql','drafts/garden_items_history_staging.sql','drafts/garden_dashboard_staging.sql','tests/session_database.sql']) {
    await db.exec(await readFile(new URL(`../${path}`,import.meta.url),'utf8'));
  }
  const hash='a'.repeat(64),other='b'.repeat(64),op=n=>`f0000000-0000-4000-8000-${String(n).padStart(12,'0')}`;
  await db.exec('SET ROLE service_role');
  for(const [i,token] of [hash,other].entries()) await db.query(`SELECT public.issue_telegram_session($1,'Synthetic care test',$2,$3,
    floor(extract(epoch FROM clock_timestamp()))::bigint)`,[String(9107199254740010n+BigInt(i)),String(i+1).repeat(64),token]);
  async function create(token,n,plant) { return (await db.query(`SELECT public.create_garden_entry($1,$2,$3,'2026-01-01') r`,[token,op(n),plant])).rows[0].r.garden_entry_id; }
  const a=await create(hash,1,'A'),sibling=await create(hash,2,'A'),d=await create(other,1,'D');
  const dashboard=(await db.query('SELECT public.read_garden_dashboard($1) r',[hash])).rows[0].r;
  assert.equal(dashboard.entries.length,2);assert.ok(dashboard.entries[0].common_name);
  assert.deepEqual((await db.query('SELECT public.read_garden_dashboard($1) r',['f'.repeat(64)])).rows[0].r,{error:'invalid_session'});
  const chosen=(await db.query("SELECT public.create_garden_entry($1,$2,'D','2026-01-01',NULL,NULL,5) r",[hash,op(999)])).rows[0].r.garden_entry_id;
  const personal=(await db.query('SELECT * FROM public.garden_tasks WHERE garden_entry_id=$1',[chosen])).rows;
  assert.equal(personal.length,1);assert.equal(personal[0].source_template_item_id,null);assert.equal(personal[0].interval_days,5);
  assert.equal(personal[0].record_kind,'check');assert.equal(personal[0].reminder_enabled,true);
  await db.exec('RESET ROLE');await db.query('DELETE FROM public.garden_entries WHERE garden_entry_id=$1',[chosen]);await db.exec('SET ROLE service_role');
  const read=async(id=a,token=hash)=>(await db.query('SELECT public.read_garden_workspace($1,$2) r',[token,id])).rows[0].r;
  const siblingBefore=await read(sibling),dBefore=await read(d,other);
  await db.exec('RESET ROLE');
  const catalogueBefore=(await db.query('SELECT * FROM public.plant_care_templates ORDER BY template_item_id')).rows;
  await db.exec('SET ROLE service_role');
  const original=await read(),expected=original.tasks.map(({garden_task_id,description})=>({garden_task_id,description}));
  const id=op(900);
  assert.equal((await db.query('SELECT public.edit_garden_plan($1,$2,$3,$4,$5) r',
    [hash,op(3),a,JSON.stringify(expected),JSON.stringify([...expected,{garden_task_id:id,description:'Personal check'}])])).rows[0].r.success,true);
  let base=await read(); assert.ok(base.revision>original.revision);
  async function change(n,kind,payload,{token=hash,entry=a,revision=base.revision}={}) {
    return (await db.query('SELECT public.mutate_garden_care($1,$2,$3,$4,$5,$6) r',
      [token,op(n),entry,revision,kind,JSON.stringify(payload)])).rows[0].r;
  }
  const schedule={task_id:id,record_kind:'check',enabled:true,interval_days:3};
  assert.deepEqual(await change(10,'task.schedule',schedule,{token:other}),{error:'not_found'});
  assert.deepEqual(await read(a,other),{error:'not_found'});
  assert.deepEqual(await change(10,'task.schedule',{...schedule,source_template_item_id:1}),{error:'invalid_request'});
  for(const interval of [0,-1,3651,1.5,null]) assert.deepEqual(await change(10,'task.schedule',{...schedule,interval_days:interval}),{error:'invalid_request'});
  assert.equal((await change(10,'task.schedule',schedule)).success,true);
  assert.equal((await change(10,'task.schedule',schedule)).success,true);
  assert.deepEqual(await change(10,'task.schedule',{...schedule,interval_days:5}),{error:'operation_conflict'});
  assert.deepEqual(await change(11,'note',{text:'stale'}),{error:'plan_conflict'});
  base=await read();
  const task=()=>base.tasks.find(t=>t.garden_task_id===id);
  const reminders=async(token=hash)=>(await db.query('SELECT public.read_garden_reminders($1) r',[token])).rows[0].r.reminders;
  assert.equal((await reminders()).length,1);
  assert.equal((await reminders())[0].entry.garden_entry_id,a);
  assert.deepEqual(await reminders(other),[]);
  assert.equal(task().record_kind,'check'); assert.equal(task().interval_days,3);
  const when=new Date(Date.now()-60000).toISOString();
  const record={kind:'observation',task_id:id,moisture:'dry',occurred_at:when,note:'Observed only'};
  assert.equal((await change(12,'record',record)).success,true);
  assert.equal((await change(12,'record',record)).success,true);
  base=await read(); assert.equal(base.records.length,1); assert.equal(base.records[0].kind,'observation');
  assert.equal(new Date(task().last_done_at).getTime(),new Date(when).getTime());
  const last=task().last_done_at;
  assert.equal((await change(13,'record',{...record,kind:'watered',task_id:null,moisture:null,note:'Watered separately'})).success,true);
  base=await read(); assert.equal(base.records.length,2); assert.equal(task().last_done_at,last);
  assert.deepEqual(await change(14,'record',{...record,kind:'watered',moisture:null}),{error:'invalid_request'});
  assert.deepEqual(await change(14,'record',{...record,occurred_at:'2099-01-01T00:00:00Z'}),{error:'invalid_request'});
  assert.deepEqual(await change(14,'record',{...record,occurred_at:'2026-99-99T00:00:00Z'}),{error:'invalid_request'});
  assert.equal((await change(15,'note',{text:'My plant note'})).success,true); base=await read(); assert.equal(base.notes,'My plant note');
  const milestone=base.tasks.find(t=>t.item_type==='Milestone');
  assert.equal((await change(16,'task.complete',{task_id:milestone.garden_task_id,done:true})).success,true);
  base=await read(); assert.equal(base.tasks.find(t=>t.garden_task_id===milestone.garden_task_id).is_done,true);
  assert.equal((await change(17,'status',{active:false})).success,true); base=await read(); assert.equal(base.entry.status,'stopped');
  assert.deepEqual(await reminders(),[]);
  assert.deepEqual(await change(18,'record',record),{error:'invalid_request'});
  assert.equal((await change(19,'status',{active:true})).success,true); base=await read();
  assert.equal((await reminders()).length,1);
  assert.equal((await change(20,'task.schedule',{...schedule,enabled:false,interval_days:null})).success,true); base=await read();
  assert.equal(task().reminder_enabled,false); assert.equal(task().interval_days,null);
  assert.deepEqual(await reminders(),[]);
  // Removing a task keeps its history and detaches only the task link.
  const remaining=base.tasks.filter(t=>t.garden_task_id!==id).map(({garden_task_id,description})=>({garden_task_id,description}));
  assert.equal((await db.query('SELECT public.edit_garden_plan($1,$2,$3,$4,$5) r',[hash,op(30),a,
    JSON.stringify(base.tasks.map(({garden_task_id,description})=>({garden_task_id,description}))),JSON.stringify(remaining)])).rows[0].r.success,true);
  base=await read(); assert.equal(base.records.length,2);
  assert.equal(base.records.find(r=>r.kind==='observation').garden_task_id,null);
  assert.equal(base.records.find(r=>r.kind==='observation').task_description,'Personal check');
  async function manage(n,kind,payload,{entry=a,token=hash,revision=base.revision}={}) {
    return (await db.query('SELECT public.manage_garden_entry($1,$2,$3,$4,$5,$6) r',
      [token,op(n),entry,revision,kind,JSON.stringify(payload)])).rows[0].r;
  }
  const settings={nickname:'My renamed garden',start_date:'2026-01-01',stage_id:null,conditions:{growing_place:'Balcony'}};
  const tasksBeforeSettings=base.tasks;
  assert.deepEqual(await manage(31,'settings',settings,{token:other}),{error:'not_found'});
  assert.deepEqual(await manage(31,'settings',{...settings,stage_id:'not-applicable'}),{error:'invalid_stage'});
  assert.deepEqual(await manage(31,'settings',{...settings,conditions:{owner:other}}),{error:'invalid_request'});
  assert.equal((await manage(31,'settings',settings)).success,true);
  assert.equal((await manage(31,'settings',settings)).success,true);
  base=await read();assert.equal(base.entry.nickname,'My renamed garden');assert.deepEqual(base.tasks,tasksBeforeSettings);
  assert.equal((await db.query('SELECT public.read_garden_overview($1,$2) r',[hash,a])).rows[0].r.settings.growing_place,'Balcony');
  const deleted=await create(hash,4,'A'),toDelete=await read(deleted);
  assert.deepEqual(await manage(40,'delete',{}, {entry:deleted,token:other,revision:toDelete.revision}),{error:'not_found'});
  assert.equal((await manage(40,'delete',{}, {entry:deleted,revision:toDelete.revision})).success,true);
  assert.equal((await manage(40,'delete',{}, {entry:deleted,revision:toDelete.revision})).success,true);
  assert.deepEqual(await read(deleted),{error:'not_found'});
  assert.equal(await create(hash,4,'A'),deleted);
  assert.deepEqual(await read(deleted),{error:'not_found'}); // Delayed create retry cannot resurrect.
  const personalEntry=await create(hash,5,'D'),itemBase=await read(personalEntry),itemPayload={item_type:'Milestone',description:'My observed progress'};
  const addItem=async(n=50,token=hash)=>(await db.query('SELECT public.create_garden_item($1,$2,$3,$4,$5,$6) r',
    [token,op(n),personalEntry,itemBase.revision,'item.create',JSON.stringify(itemPayload)])).rows[0].r;
  assert.deepEqual(await addItem(50,other),{error:'not_found'});
  assert.equal((await addItem()).success,true);assert.equal((await addItem()).success,true);
  assert.equal((await read(personalEntry)).tasks.length,1);
  const added=(await db.query('SELECT * FROM public.garden_tasks WHERE garden_entry_id=$1',[personalEntry])).rows[0];
  assert.equal(added.item_type,'Milestone');assert.equal(added.source_template_item_id,null);assert.equal(added.reminder_enabled,false);
  assert.deepEqual(await addItem(51),{error:'plan_conflict'});
  await db.query(`INSERT INTO public.garden_care_records(garden_entry_id,kind,occurred_at,note)
    SELECT $1,'watered',clock_timestamp() - n*interval '1 minute','Synthetic history '||n FROM generate_series(1,21) n`,[personalEntry]);
  const history=async(offset=0,token=hash)=>(await db.query('SELECT public.read_garden_history($1,$2,$3) r',[token,personalEntry,offset])).rows[0].r;
  const firstHistory=await history(),secondHistory=await history(20);
  assert.equal(firstHistory.records.length,20);assert.equal(firstHistory.next_offset,20);
  assert.equal(secondHistory.records.length,1);assert.equal(secondHistory.next_offset,null);
  assert.equal(new Set([...firstHistory.records,...secondHistory.records].map(r=>r.record_id)).size,21);
  assert.deepEqual(await history(0,other),{error:'not_found'});assert.deepEqual(await history(-1),{error:'invalid_request'});
  assert.deepEqual(await read(sibling),siblingBefore); assert.deepEqual(await read(d,other),dBefore);
  // Receipt insert failure must roll back the preceding note write and revision.
  await db.exec(`RESET ROLE; CREATE FUNCTION private.fail_care_receipt() RETURNS trigger LANGUAGE plpgsql AS $$
    BEGIN RAISE EXCEPTION 'Synthetic rollback'; END $$;
    CREATE TRIGGER fail_care_receipt BEFORE INSERT ON private.garden_care_requests
    FOR EACH ROW EXECUTE FUNCTION private.fail_care_receipt(); SET ROLE service_role`);
  await assert.rejects(change(21,'note',{text:'must roll back'}),{code:'P0001'});
  assert.deepEqual(await read(),base);
  await db.exec('RESET ROLE');
  assert.deepEqual((await db.query('SELECT * FROM public.plant_care_templates ORDER BY template_item_id')).rows,catalogueBefore);
  for(const role of ['anon','authenticated','dampka_catalogue_reader']) {
    await db.exec(`SET ROLE ${role}`); await assert.rejects(read(),{code:'42501'});
    await assert.rejects(change(22,'note',{text:'denied'}),{code:'42501'});
    await assert.rejects(db.query('SELECT * FROM public.garden_care_records'),{code:'42501'}); await db.exec('RESET ROLE');
  }
  await db.exec('SET ROLE service_role');
  await db.query("SELECT public.app_session_action($1,'session.logout_all',NULL)",[hash]);
  assert.deepEqual(await read(),{error:'invalid_session'});
  assert.deepEqual(await change(10,'task.schedule',schedule),{error:'invalid_session'});
});

test('workspace HTTP routes remain staging only and hash session tokens',async()=>{
  const id='f0000000-0000-4000-8000-000000000001',token='a'.repeat(43),config={allowedOrigins:'http://127.0.0.1:7357'};
  const body={action:'gardens.care.save',garden_entry_id:id,operation_id:id,expected_revision:0,kind:'note',payload:{text:'Private'}};
  const req=b=>new Request('http://127.0.0.1:8001/dampka-api',{method:'POST',headers:{'Content-Type':'application/json',Authorization:`Bearer ${token}`},body:JSON.stringify(b)});
  const no=()=>assert.fail('unexpected RPC');
  assert.equal((await apiHandler({allowedOrigins:'https://dampka.netlify.app'},no)(req(body))).status,400);
  const handler=apiHandler(config,async(name,args)=>{
    assert.equal(name,'mutate_garden_care');assert.equal(args.p_token_hash,await sha256(token));
    return {success:true,garden_entry_id:id,private_extra:'omit'};
  },{staging:true});
  assert.deepEqual(await (await handler(req(body))).json(),{success:true,garden_entry_id:id});
  for(const extra of [{user_id:id},{expected_revision:-1},{payload:[]},{kind:'delete'}])
    assert.equal((await apiHandler(config,no,{staging:true})(req({...body,...extra}))).status,400);
});
