import type {Rpc,Settings} from '../_shared/backend.ts';
import {sha256} from '../_shared/crypto.ts';
import {cors,failure,HttpError,readJson,response} from '../_shared/http.ts';

export const photoBucket='dampka-private-garden-staging';
const stagingStorage = {
  url: 'https://ekdijwnjkgvyruvsneqz.supabase.co',
  bucket: photoBucket,
  localOrigin: 'http://127.0.0.1:7357',
};
export const productionPhotoStorage = {
  url: 'https://kugffyrzcegwykinenjs.supabase.co',
  bucket: 'dampka-private-garden',
};
type PhotoStorage = typeof productionPhotoStorage & { localOrigin?: string };
export const maxPhotoBytes=5*1024*1024;
const uuid=/^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/;
const objectPath=/^[0-9a-f-]{36}\/[0-9a-f-]{36}\/[0-9a-f-]{36}\.(png|jpg)$/;
export function validatePhoto(bytes:Uint8Array,mime:string){
  if(bytes.length<24||bytes.length>maxPhotoBytes)throw new HttpError(400,'invalid_photo');
  let width=0,height=0;
  const view=new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength);
  if(mime==='image/png'&&[137,80,78,71,13,10,26,10].every((b,i)=>bytes[i]===b)&&
    String.fromCharCode(...bytes.subarray(12,16))==='IHDR'){
    width=view.getUint32(16);height=view.getUint32(20);
  }else if(mime==='image/jpeg'&&bytes[0]===255&&bytes[1]===216){
    let i=2;
    while(i+4<bytes.length){
      if(bytes[i++]!==255)break;
      while(i<bytes.length&&bytes[i]===255)i++;
      const marker=bytes[i++];
      if(marker===218||marker===217)break;
      if(marker===1||(marker>=208&&marker<=215))continue;
      if(i+2>bytes.length)break;
      const length=view.getUint16(i);
      if(length<2||i+length>bytes.length)break;
      if([192,193,194,195,197,198,199,201,202,203,205,206,207].includes(marker)&&length>=8){
        height=view.getUint16(i+3);width=view.getUint16(i+5);break;
      }
      i+=length;
    }
  }
  if(width<1||height<1||width>8000||height>8000||width*height>16000000)throw new HttpError(400,'invalid_photo');
}
function checked(result:unknown):Record<string,any>{
  if(!result||typeof result!=='object')throw new HttpError(503,'operation_failed');
  const r=result as Record<string,any>,code=r.error;
  if(code==='invalid_session')throw new HttpError(401,code);
  if(code==='not_found')throw new HttpError(404,code);
  if(code==='operation_conflict')throw new HttpError(409,code);
  if(code==='photo_entry_full'||code==='photo_account_full'||code==='photo_storage_full')throw new HttpError(422,code);
  if(code==='photo_minute_limit'||code==='photo_day_limit')throw new HttpError(429,code);
  if(code==='invalid_request')throw new HttpError(400,code);
  if(code)throw new HttpError(503,'operation_failed');
  return r;
}
function publicPhoto(r:Record<string,any>){return {photo_id:r.photo_id,caption:r.caption,taken_at:r.taken_at,
  created_at:r.created_at,mime_type:r.mime_type};}
function storage(config:Settings,target:PhotoStorage,path:string,init:RequestInit,request:typeof fetch){
  if(config.supabaseUrl!==target.url||!config.serviceKey)throw new HttpError(503,'server_configuration_error');
  return request(`${config.supabaseUrl}/storage/v1/${path}`,{...init,headers:{
    apikey:config.serviceKey,...(config.serviceKey.startsWith('sb_secret_')?{}:{Authorization:`Bearer ${config.serviceKey}`}),
    ...init.headers},signal:AbortSignal.timeout(15000),redirect:'error'});
}
async function imageBytes(r:Response){
  if(!r.ok||!r.body)throw new HttpError(503,'photo_unavailable');
  const declared=r.headers.get('content-length');
  if(declared&&(!/^\d+$/.test(declared)||Number(declared)>maxPhotoBytes))throw new HttpError(503,'photo_unavailable');
  const reader=r.body.getReader(),parts:Uint8Array[]=[];let size=0;
  try{while(true){const next=await reader.read();if(next.done)break;size+=next.value.length;
    if(size>maxPhotoBytes)throw new HttpError(503,'photo_unavailable');parts.push(next.value);}}
  finally{await reader.cancel().catch(()=>{});}
  const bytes=new Uint8Array(size);let offset=0;for(const part of parts){bytes.set(part,offset);offset+=part.length;}return bytes;
}
async function digest(bytes:Uint8Array){return Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',Uint8Array.from(bytes).buffer)),b=>b.toString(16).padStart(2,'0')).join('');}
function encode(bytes:Uint8Array){let binary='';for(let i=0;i<bytes.length;i+=8192)binary+=String.fromCharCode(...bytes.subarray(i,i+8192));return btoa(binary);}

// The delayed durable queue covers a deletion racing with an in-flight upload.
// Failed cleanup stays queued; no public or signed image URLs are issued.
export async function cleanStagingPhotos(config:Settings,rpc:Rpc,request=fetch,target:PhotoStorage=stagingStorage){
  if(config.supabaseUrl!==target.url||!config.serviceKey)throw new HttpError(503,'server_configuration_error');
  const jobs=await rpc('garden_photo_cleanup_jobs',{});
  if(!Array.isArray(jobs)||jobs.length>20)throw new HttpError(503,'operation_failed');
  for(const path of jobs){
    if(typeof path!=='string'||!objectPath.test(path))throw new HttpError(503,'operation_failed');
    const removed=await storage(config,target,`object/${target.bucket}`,{method:'DELETE',headers:{'Content-Type':'application/json'},
      body:JSON.stringify({prefixes:[path]})},request);
    if(!removed.ok)throw new HttpError(503,'photo_unavailable');
    await rpc('complete_garden_photo_cleanup',{p_object_path:path});
  }
}

export function stagingPhotoHandler(config:Settings,rpc:Rpc,request=fetch,target:PhotoStorage=stagingStorage){
 return async(req:Request)=>{
  let headers:Record<string,string>={};
  try{
    if(config.supabaseUrl!==target.url)throw new HttpError(503,'server_configuration_error');
    headers=cors(req,config.allowedOrigins,target.localOrigin);
    if(req.method==='OPTIONS')return new Response(null,{status:204,headers});
    if(req.method!=='POST')throw new HttpError(405,'method_not_allowed');
    const auth=/^Bearer ([A-Za-z0-9_-]{43})$/i.exec(req.headers.get('authorization')??'');
    if(!auth)throw new HttpError(401,'invalid_session');
    const body=await readJson(req,7*1024*1024),action=body.action;
    if(!['list','upload','get','delete'].includes(action as string)||typeof body.garden_entry_id!=='string'||!uuid.test(body.garden_entry_id))throw new HttpError(400,'invalid_request');
    const allowed=action==='upload'?['action','garden_entry_id','operation_id','caption','taken_at','mime_type','bytes']
      : action==='list'?['action','garden_entry_id','offset']:['action','garden_entry_id','photo_id',...(action==='delete'?['operation_id']:[])];
    if(Object.keys(body).some(k=>!allowed.includes(k))||((action==='get'||action==='delete')&&
      (typeof body.photo_id!=='string'||!uuid.test(body.photo_id)))||((action==='upload'||action==='delete')&&
      (typeof body.operation_id!=='string'||!uuid.test(body.operation_id))))throw new HttpError(400,'invalid_request');
    const args={p_token_hash:await sha256(auth[1]),p_garden_entry_id:body.garden_entry_id};
    const call=async(p_action:string,extra:Record<string,unknown>={})=>checked(await rpc('garden_photo_action',{...args,p_action,...extra}));
    if(action==='list'){
      const offset=body.offset??0;
      if(!Number.isInteger(offset)||(offset as number)<0||(offset as number)>9999999)throw new HttpError(400,'invalid_request');
      const r=await call('list',{p_payload:{offset}});
      if(!Array.isArray(r.photos)||r.photos.length>50)throw new HttpError(503,'operation_failed');
      const usage=r.usage && {entry_count:r.usage.entry_count,account_count:r.usage.account_count,bytes:r.usage.bytes};
      return response({photos:r.photos.map(publicPhoto),next_offset:r.next_offset,usage},200,headers);
    }
    if(action==='upload'){
      if(typeof body.bytes!=='string'||body.bytes.length>Math.ceil(maxPhotoBytes/3)*4||
        body.bytes.length%4!==0||!/^[A-Za-z0-9+/]*={0,2}$/.test(body.bytes)||
        typeof body.caption!=='string'||[...body.caption].length>2000||!['image/jpeg','image/png'].includes(body.mime_type as string)||
        (body.taken_at!==null&&(typeof body.taken_at!=='string'||body.taken_at.length>40)))throw new HttpError(400,'invalid_photo');
      const bytes=Uint8Array.from(atob(body.bytes),c=>c.charCodeAt(0));validatePhoto(bytes,body.mime_type as string);
      const r=await call('prepare',{p_operation_id:body.operation_id,p_payload:{caption:body.caption,taken_at:body.taken_at,
        mime_type:body.mime_type,size:bytes.length,sha256:await digest(bytes)}});
      if(!uuid.test(r.photo_id)||!objectPath.test(r.object_path))throw new HttpError(503,'operation_failed');
      if(r.status==='pending'){
        const uploaded=await storage(config,target,`object/${target.bucket}/${r.object_path}`,{method:'POST',headers:{'Content-Type':body.mime_type as string,
          'x-upsert':'true','cache-control':'no-store'},body:bytes},request);
        if(!uploaded.ok)throw new HttpError(503,'photo_unavailable');
        try{await call('finish',{p_photo_id:r.photo_id});}
        catch(e){await rpc('abandon_garden_photo',{p_photo_id:r.photo_id,p_object_path:r.object_path}).catch(()=>{});throw e;}
      }else if(r.status!=='ready')throw new HttpError(503,'operation_failed');
      const confirmed=await call('get',{p_photo_id:r.photo_id});
      return response({photo:publicPhoto(confirmed)},200,headers);
    }
    const r=await call(action as string,{p_photo_id:body.photo_id,...(action==='delete'?{p_operation_id:body.operation_id}:{})});
    if(action==='delete')return response({success:true,photo_id:body.photo_id},200,headers);
    if(!objectPath.test(r.object_path))throw new HttpError(503,'operation_failed');
    const bytes=await imageBytes(await storage(config,target,`object/authenticated/${target.bucket}/${r.object_path}`,{method:'GET'},request));
    if(bytes.length!==r.byte_size||await digest(bytes)!==r.sha256)throw new HttpError(503,'photo_unavailable');
    const confirmed=await call('get',{p_photo_id:body.photo_id});
    if(confirmed.object_path!==r.object_path||confirmed.sha256!==r.sha256)throw new HttpError(503,'operation_failed');
    return response({photo:publicPhoto(confirmed),bytes:encode(bytes)},200,headers);
  }catch(e){return failure(e,headers);}
 };
}
