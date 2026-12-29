import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {test} from 'node:test';
import {PGlite} from '../../build/catalogue-sql-test/node_modules/@electric-sql/pglite/dist/index.js';
import {stagingPhotoHandler,validatePhoto,cleanStagingPhotos} from '../functions/dampka-api/staging_photos.ts';
import {sha256} from '../functions/_shared/crypto.ts';

test('private photo metadata: owner checks, stable uploads, deletion replay, revocation and durable entry cleanup',async t=>{
 const db=new PGlite();t.after(()=>db.close());
 await db.exec('CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role BYPASSRLS');
 for(const p of ['drafts/catalogue_staging_fixture.sql','drafts/catalogue_reader.sql','drafts/catalogue_details_staging.sql',
  'drafts/catalogue_details_staging_fixture.sql','drafts/garden_ownership_staging.sql','migrations/20261128202412_telegram_session_security.sql',
  'drafts/garden_create_staging.sql','drafts/garden_plan_edit_staging.sql','drafts/garden_plan_membership_staging.sql',
  'drafts/garden_care_staging.sql','drafts/garden_management_staging.sql','drafts/garden_photos_staging.sql','tests/session_database.sql'])
  await db.exec(await readFile(new URL(`../${p}`,import.meta.url),'utf8'));
 const hash='a'.repeat(64),other='b'.repeat(64),op=n=>`f0000000-0000-4000-8000-${String(n).padStart(12,'0')}`;
 await db.exec('SET ROLE service_role');
 for(const [i,key]of[hash,other].entries())await db.query(`SELECT public.issue_telegram_session($1,'Synthetic photo test',$2,$3,
  floor(extract(epoch FROM clock_timestamp()))::bigint)`,[String(9107199254740030n+BigInt(i)),String(i+1).repeat(64),key]);
 const create=async(key,n)=>(await db.query(`SELECT public.create_garden_entry($1,$2,'A','2026-01-01') r`,[key,op(n)])).rows[0].r.garden_entry_id;
 const a=await create(hash,1),sibling=await create(hash,2),d=await create(other,1);
 const payload={caption:'My private image',mime_type:'image/png',sha256:'c'.repeat(64),size:300,taken_at:null};
 const call=async(action,{token=hash,entry=a,photo=null,operation=null,data={}}={})=>(await db.query(
  'SELECT public.garden_photo_action($1,$2,$3,$4,$5,$6) r',[token,action,entry,photo,operation,JSON.stringify(data)])).rows[0].r;
 assert.deepEqual(await call('prepare',{token:other,operation:op(10),data:payload}),{error:'not_found'});
 assert.deepEqual(await call('prepare',{operation:op(10),data:{...payload,object_path:'outside'}}),{error:'invalid_request'});
 const first=await call('prepare',{operation:op(10),data:payload});assert.equal(first.status,'pending');
 assert.match(first.object_path,new RegExp(`^[0-9a-f-]{36}/${a}/${first.photo_id}\\.png$`));
 assert.deepEqual(await call('list'),{photos:[],next_offset:null});
 assert.deepEqual(await call('prepare',{operation:op(10),data:payload}),first);
 assert.deepEqual(await call('prepare',{operation:op(10),data:{...payload,caption:'Changed retry'}}),{error:'operation_conflict'});
 assert.deepEqual(await call('get',{photo:first.photo_id}),{error:'not_found'});
 assert.equal((await call('finish',{photo:first.photo_id})).status,'ready');
 assert.equal((await call('finish',{photo:first.photo_id})).status,'ready');
 assert.equal((await call('list')).photos.length,1);
 assert.equal((await call('list')).photos[0].object_path,undefined);
 assert.deepEqual(await call('get',{photo:first.photo_id,entry:sibling}),{error:'not_found'});
 assert.deepEqual(await call('get',{photo:first.photo_id,entry:d,token:other}),{error:'not_found'});
 assert.equal((await call('delete',{photo:first.photo_id,operation:op(11)})).status,'deleted');
 assert.equal((await call('delete',{photo:first.photo_id,operation:op(11)})).status,'deleted');
 assert.deepEqual(await call('get',{photo:first.photo_id}),{error:'not_found'});
 assert.deepEqual(await call('prepare',{operation:op(10),data:payload}),{error:'not_found'});
 const second=await call('prepare',{operation:op(12),data:payload});await call('finish',{photo:second.photo_id});
 const base=(await db.query('SELECT public.read_garden_overview($1,$2) r',[hash,a])).rows[0].r;
 assert.equal((await db.query("SELECT public.manage_garden_entry($1,$2,$3,$4,'delete','{}') r",[hash,op(13),a,base.revision])).rows[0].r.success,true);
 assert.deepEqual(await call('get',{photo:second.photo_id}),{error:'not_found'});
 assert.equal((await db.query('SELECT count(*) n FROM private.garden_photo_cleanup')).rows[0].n,2);
 // Cleanup survives removal and waits for uploads already in flight.
 assert.deepEqual((await db.query('SELECT public.garden_photo_cleanup_jobs() jobs')).rows[0].jobs,[]);
 await db.exec("UPDATE private.garden_photo_cleanup SET not_before=clock_timestamp()-interval '1 second'");
 const jobs=(await db.query('SELECT public.garden_photo_cleanup_jobs() jobs')).rows[0].jobs;assert.equal(jobs.length,2);
 for(const path of jobs)await db.query('SELECT public.complete_garden_photo_cleanup($1)',[path]);
 assert.equal((await db.query('SELECT count(*) n FROM private.garden_photo_cleanup')).rows[0].n,0);
 await db.exec('RESET ROLE');
 for(const role of ['anon','authenticated','dampka_catalogue_reader']){
  await db.exec(`SET ROLE ${role}`);await assert.rejects(call('list'),{code:'42501'});
  await assert.rejects(db.query('SELECT * FROM public.garden_photos'),{code:'42501'});await db.exec('RESET ROLE');
 }
 await db.exec('SET ROLE service_role');await db.query("SELECT public.app_session_action($1,'session.logout_all',NULL)",[hash]);
 assert.deepEqual(await call('list',{entry:sibling}),{error:'invalid_session'});
});

const config={allowedOrigins:'http://127.0.0.1:7357',supabaseUrl:'https://ekdijwnjkgvyruvsneqz.supabase.co',serviceKey:'sb_secret_synthetic'};
const entry='f0000000-0000-4000-8000-000000000001',photo='f0000000-0000-4000-8000-000000000002',token='a'.repeat(43);
const path=`${entry}/${entry}/${photo}.png`;
const req=body=>new Request('http://127.0.0.1:8001/garden-photos',{method:'POST',headers:{Origin:config.allowedOrigins,Authorization:`Bearer ${token}`,'Content-Type':'application/json'},body:JSON.stringify(body)});
test('private photo HTTP: session/owner denial never fetches Storage, wrong project rejected, bytes bounded and no URLs issued',async()=>{
 const no=()=>assert.fail('unexpected storage call');
 const denied=stagingPhotoHandler(config,async(name,args)=>{
  assert.equal(name,'garden_photo_action');assert.equal(args.p_token_hash,await sha256(token));return {error:'not_found'};
 },no);
 assert.equal((await denied(req({action:'get',garden_entry_id:entry,photo_id:photo}))).status,404);
 assert.equal((await stagingPhotoHandler({...config,supabaseUrl:'https://production.invalid'},no,no)(req({}))).status,503);
 assert.equal((await denied(req({action:'get',garden_entry_id:entry,photo_id:photo,object_path:path}))).status,400);
 const png=new Uint8Array(await readFile(new URL('../../assets/capstone_ui/leaf.png',import.meta.url)));validatePhoto(png,'image/png');
 for(const [bytes,mime]of [[new Uint8Array(30),'image/png'],[png,'image/svg+xml']])assert.throws(()=>validatePhoto(bytes,mime));
 const big=png.slice();new DataView(big.buffer).setUint32(16,9000);assert.throws(()=>validatePhoto(big,'image/png'));
 let calls=0;const digest=Buffer.from(await crypto.subtle.digest('SHA-256',png)).toString('hex');
 const row={photo_id:photo,object_path:path,byte_size:png.length,sha256:digest,mime_type:'image/png',caption:'Private',taken_at:null,created_at:new Date().toISOString(),status:'ready'};
 const handler=stagingPhotoHandler(config,async()=>{calls++;return calls===2?{error:'invalid_session'}:row;},async(url,init)=>{
  assert.equal(new URL(url).hostname,'ekdijwnjkgvyruvsneqz.supabase.co');assert.equal(init.headers.apikey,config.serviceKey);
  assert.equal(init.headers.Authorization,undefined);assert.equal(init.redirect,'error');return new Response(png);
 });
 assert.equal((await handler(req({action:'get',garden_entry_id:entry,photo_id:photo}))).status,401);
 calls=0;const success=stagingPhotoHandler(config,async()=>row,async()=>new Response(png));
 const r=await success(req({action:'get',garden_entry_id:entry,photo_id:photo}));assert.equal(r.status,200);assert.equal(r.headers.get('cache-control'),'no-store');
 const body=await r.json();assert.equal(body.photo.object_path,undefined);assert.equal(body.url,undefined);assert.deepEqual(Buffer.from(body.bytes,'base64'),Buffer.from(png));
});
test('cleanup failure retains its durable job; successful delete acknowledges only the exact queued path',async()=>{
 const calls=[];const rpc=async(name,args)=>{calls.push([name,args]);return name==='garden_photo_cleanup_jobs'?[path]:null;};
 await assert.rejects(cleanStagingPhotos(config,rpc,async()=>new Response('',{status:503})));
 assert.equal(calls.length,1);calls.length=0;
 await cleanStagingPhotos(config,rpc,async(url,init)=>{assert.deepEqual(JSON.parse(init.body),{prefixes:[path]});return Response.json([]);});
 assert.deepEqual(calls[1],['complete_garden_photo_cleanup',{p_object_path:path}]);
});

test('photo upload sends only checked bytes to private staging Storage and a lost response reuses the ready object',async()=>{
 const png=new Uint8Array(await readFile(new URL('../../assets/capstone_ui/leaf.png',import.meta.url))),encoded=Buffer.from(png).toString('base64');
 const row={photo_id:photo,object_path:path,byte_size:png.length,mime_type:'image/png',caption:'Synthetic',taken_at:null,
  sha256:Buffer.from(await crypto.subtle.digest('SHA-256',png)).toString('hex'),created_at:new Date().toISOString(),status:'pending'};
 let ready=false,writes=0;
 const handler=stagingPhotoHandler(config,async(name,args)=>{
  assert.equal(name,'garden_photo_action');assert.equal(args.p_token_hash,await sha256(token));
  if(args.p_action==='prepare'){
   assert.equal(args.p_payload.sha256,row.sha256);assert.equal(args.p_payload.size,png.length);assert.equal(args.p_payload.bytes,undefined);
   return {...row,status:ready?'ready':'pending'};
  }
  if(args.p_action==='finish')ready=true;
  return {...row,status:'ready'};
 },async(url,init)=>{
  writes++;assert.equal(init.method,'POST');assert.equal(init.headers['Content-Type'],'image/png');
  assert.equal(init.headers.apikey,config.serviceKey);assert.equal(init.headers.Authorization,undefined);
  assert.deepEqual(new Uint8Array(init.body),png);return Response.json({});
 });
 const body={action:'upload',garden_entry_id:entry,operation_id:photo,mime_type:'image/png',caption:'Synthetic',taken_at:null,bytes:encoded};
 for(let i=0;i<2;i++){
  const result=await handler(req(body));assert.equal(result.status,200);const data=await result.json();
  assert.equal(data.photo.photo_id,photo);assert.equal(data.photo.object_path,undefined);
 }
 assert.equal(writes,1);
});
