// Projection for the explicitly approved staging workbook. No raw import rows.
const fields=new Set(['description','light','soil_and_pot','when_to_water','edibility_status','edible_parts',
 'how_to_harvest','harvest_days_estimate','human_safety','pet_safety','propagation_method','propagation_steps',
 'common_pests','humidity_optional','min_temp_c_optional','max_temp_c_optional','review_notes','approval_label',
 'soil_check_method','soil_exception','soil_reminder_message','soil_interval_caveat','fertilizer_beginner',
 'fertilizer_when','fertilizer_product','fertilizer_frequency_reference','fertilizer_avoid','fertilizer_evidence',
 'fertilizer_scope','safety_avoid','safety_food_status','pet_safety_status','pet_safety_explanation','human_safety_explanation']);
function object(v:unknown):Record<string,unknown>{if(!v||typeof v!=='object'||Array.isArray(v))throw new Error('invalid_profile');return v as Record<string,unknown>;}
function text(v:unknown,max=16000){if(typeof v!=='string'||[...v].length>max)throw new Error('invalid_profile');return v;}
function url(v:unknown){const s=text(v,2000),u=new URL(s);if(u.protocol!=='https:'||!u.hostname||u.username||u.password||/\s/.test(s))throw new Error('invalid_profile');return s;}
export function catalogueProfile(value:unknown){
 if(value===null)return null;
 const p=object(value),f=object(p.fields);
 if(Object.keys(f).some(k=>!fields.has(k))||!Array.isArray(p.sources)||p.sources.length>100||
  !Array.isArray(p.problems)||p.problems.length>20||!Array.isArray(p.stages)||p.stages.length>4)throw new Error('invalid_profile');
 const projected:Record<string,string>={};for(const [key,v]of Object.entries(f))projected[key]=text(v);
 return {fields:projected,
  sources:p.sources.map(v=>{const r=object(v);return {url:url(r.url),supports:text(r.supports,2000),notes:text(r.notes,8000)};}),
  problems:p.problems.map(v=>{const r=object(v);return {problem:text(r.problem),likely_cause:text(r.likely_cause),fix:text(r.fix),
    source_url:url(r.source_url),notes:text(r.notes)};}),
  stages:p.stages.map(v=>{const r=object(v);if(!['YOUNG','ACTIVE','FLOWER_HARVEST','SLOW_REST'].includes(r.stage_id as string))throw new Error('invalid_profile');
    return {stage_id:r.stage_id,guidance:text(r.guidance),moisture_trigger:text(r.moisture_trigger),safety_override:text(r.safety_override),
      fertilizer_guidance:text(r.fertilizer_guidance),caveat:text(r.caveat),source_url:url(r.source_url)};}),
 };
}
