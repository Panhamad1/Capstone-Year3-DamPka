import {catalogueProfile} from '../functions/plant-library/profile.ts';
import {plantLibraryCategories,plantLibraryDifficulties} from '../functions/_shared/plant_library_request.ts';
type Row=Record<string,any>;
export type ImportSql=(sql:string,values:unknown[])=>Promise<unknown>;
export function validateWorkbook(bundle:Row){
 if(bundle.source_url!=='https://docs.google.com/spreadsheets/d/1uXYojDnNDif8xzWalJJvG4LfeAMfqpaLvL4w18IeAzk/edit'||
  !Array.isArray(bundle.profiles)||bundle.profiles.length!==30||!Array.isArray(bundle.care)||bundle.care.length!==347||
  !Array.isArray(bundle.stages)||bundle.stages.length!==120||!bundle.audit)throw new Error('unexpected_source');
 const ids=new Set<string>();
 const profiles=bundle.profiles.map((p:Row)=>{
  const r=p.plant;
  if(!/^PLANT-(00[1-9]|0[12][0-9]|030)$/.test(r?.plant_id)||ids.has(r.plant_id)||
    typeof r.common_name!=='string'||!r.common_name.trim()||typeof r.scientific_name!=='string'||!r.scientific_name.trim()||
    !plantLibraryCategories.includes(r.category)||!plantLibraryDifficulties.includes(r.difficulty)||
    typeof r.draft_status!=='string'||!r.draft_status.startsWith('APPROVED'))throw new Error('invalid_approved_profile');
  ids.add(r.plant_id);return {...r,profile_content:catalogueProfile(p.profile)};
 });
 const care=bundle.care.map((r:Row)=>{
  if(!ids.has(r.plant_id)||!['Start step','Care task','Milestone','Warning sign'].includes(r.type)||
    !/^[1-9][0-9]{0,8}$/.test(r.sequence)||typeof r.description!=='string'||!r.description.trim()||
    [...r.description].length>2000||typeof r.review_status!=='string'||!r.review_status.startsWith('APPROVED'))throw new Error('invalid_approved_care');
  return {...r,item_type:r.type,sequence:Number(r.sequence)};
 });
 const seen=new Set<string>();
 for(const r of bundle.stages){
  const key=r.plant_id+'/'+r.stage_id;
  if(!ids.has(r.plant_id)||!['YOUNG','ACTIVE','FLOWER_HARVEST','SLOW_REST'].includes(r.stage_id)||
    !['YES','NO'].includes(r.applies)||seen.has(key))throw new Error('invalid_stage');seen.add(key);
 }
 return {profiles,care,stages:bundle.stages};
}

/** Must run inside the caller's staging-only transaction after preflight. */
export async function insertWorkbook(execute:ImportSql,bundle:Row,hash:string){
 const data=validateWorkbook(bundle);
 await execute(`INSERT INTO public.plants(plant_id,common_name,scientific_name,accepted_name_or_alias,khmer_name,category,difficulty,is_published,research_status,review_notes)
  SELECT plant_id,common_name,scientific_name,nullif(accepted_name_or_alias,''),nullif(khmer_name,''),category,difficulty,true,'VERIFIED',
    'Staging prototype review mapping only. Source: '||draft_status
  FROM jsonb_to_recordset($1::text::jsonb) p(plant_id text,common_name text,scientific_name text,accepted_name_or_alias text,khmer_name text,category text,difficulty text,draft_status text)`,[JSON.stringify(data.profiles)]);
 await execute(`INSERT INTO public.plant_catalogue_profiles(plant_id,source_review_status,profile_content)
  SELECT plant_id,draft_status,profile_content FROM jsonb_to_recordset($1::text::jsonb) p(plant_id text,draft_status text,profile_content jsonb)`,[JSON.stringify(data.profiles)]);
 await execute(`INSERT INTO public.plant_care_templates(plant_id,item_type,sequence,description,care_task,schedule_policy,source_url,research_notes,source_research_row,review_status,is_active)
  SELECT plant_id,item_type,sequence,description,nullif(care_task,''),schedule_policy,source_url,
    coalesce(research_notes,'')||E'\nWorkbook status: '||review_status||E'\nCopied reminders start off; no source calendar interval is activated.',
    source_research_row,'VERIFIED',true
  FROM jsonb_to_recordset($1::text::jsonb) t(plant_id text,item_type text,sequence integer,description text,care_task text,schedule_policy text,
    source_url text,research_notes text,source_research_row text,review_status text)`,[JSON.stringify(data.care)]);
 await execute(`INSERT INTO public.plant_growth_stage_care(plant_id,stage_id,applies,moisture_trigger,water_or_inspection_stage_guidance,
  fertilizer_stage_guidance,fertilizer_frequency_reference,horticulture_source_url,rule_basis,source_specificity,numerical_interval_status,safety_override,ui_stage_selection_note)
  SELECT plant_id,stage_id,applies='YES',moisture_trigger,water_or_inspection_stage_guidance,fertilizer_stage_guidance,
    fertilizer_frequency_reference,horticulture_source_url,rule_basis,source_specificity,numerical_interval_status,safety_override,ui_stage_selection_note
  FROM jsonb_to_recordset($1::text::jsonb) s(plant_id text,stage_id text,applies text,moisture_trigger text,water_or_inspection_stage_guidance text,
    fertilizer_stage_guidance text,fertilizer_frequency_reference text,horticulture_source_url text,rule_basis text,source_specificity text,
    numerical_interval_status text,safety_override text,ui_stage_selection_note text)`,[JSON.stringify(data.stages)]);
 await execute('INSERT INTO private.catalogue_workbook_imports(source_hash,source_url,source_rows) VALUES($1,$2,$3::text::jsonb)',
  [hash,bundle.source_url,JSON.stringify(bundle.audit)]);
}
