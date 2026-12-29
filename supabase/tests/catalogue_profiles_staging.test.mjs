import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {test} from 'node:test';
import {PGlite} from '../../build/catalogue-sql-test/node_modules/@electric-sql/pglite/dist/index.js';
import {catalogueProfile} from '../functions/plant-library/profile.ts';
import {createPlantLibraryReader} from '../functions/plant-library/reader.ts';
const profile={fields:{description:'Synthetic reviewed description',approval_label:'APPROVED conditional prototype'},
 sources:[{url:'https://example.invalid/source',supports:'Synthetic evidence',notes:'Synthetic limitation'}],
 problems:[],stages:[],internal_secret:'must not serialize'};
test('profile projection excludes raw metadata and rejects unsafe sources and oversized facts',()=>{
 const projected=catalogueProfile(profile);assert.equal(projected.internal_secret,undefined);assert.equal(projected.fields.description,profile.fields.description);
 assert.throws(()=>catalogueProfile({...profile,sources:[{...profile.sources[0],url:'javascript:alert(1)'}]}));
 assert.throws(()=>catalogueProfile({...profile,fields:{...profile.fields,bot_token:'secret'}}));
 assert.throws(()=>catalogueProfile({...profile,fields:{description:'x'.repeat(16001)}}));
});
test('reviewed staging profiles follow plant publication RLS; raw workbook audit stays private',async t=>{
 const db=new PGlite();t.after(()=>db.close());
 await db.exec('CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role BYPASSRLS; CREATE SCHEMA private');
 for(const p of ['drafts/catalogue_staging_fixture.sql','drafts/catalogue_reader.sql','drafts/catalogue_details_staging.sql',
  'drafts/catalogue_details_staging_fixture.sql','drafts/catalogue_profiles_staging.sql'])await db.exec(await readFile(new URL(`../${p}`,import.meta.url),'utf8'));
 for(const id of ['A','B','C'])await db.query('INSERT INTO public.plant_catalogue_profiles VALUES($1,$2,$3)',[id,'APPROVED prototype',JSON.stringify(profile)]);
 await db.exec('SET ROLE dampka_catalogue_reader');
 assert.deepEqual((await db.query('SELECT plant_id FROM public.plant_catalogue_profiles')).rows,[{plant_id:'A'}]);
 const reader=createPlantLibraryReader(async(sql,values)=>(await db.query(sql,values)).rows,undefined,{profiles:true});
 const input={action:'list',query:'',category:null,difficulty:null,limit:1,offset:0};
 const a=await reader(input,'A');assert.equal(a.profile.fields.description,profile.fields.description);assert.equal(a.profile.internal_secret,undefined);
 assert.equal((await reader(input,'B')).profile,null);assert.equal((await reader(input,'C')).profile,null);
 assert.equal((await reader(input,'D')).profile,null);
 await assert.rejects(db.query('SELECT * FROM private.catalogue_workbook_imports'),{code:'42501'});
 await db.exec('RESET ROLE');
 for(const role of ['anon','authenticated']){
  await db.exec(`SET ROLE ${role}`);await assert.rejects(db.query('SELECT * FROM public.plant_catalogue_profiles'),{code:'42501'});await db.exec('RESET ROLE');
 }
});
