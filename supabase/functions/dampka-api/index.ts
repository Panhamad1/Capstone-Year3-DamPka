import { databaseRpc, settings } from "../_shared/backend.ts";
import { failure, HttpError } from "../_shared/http.ts";
import { apiHandler } from "./handler.ts";
import { stagingCareReader } from "./staging_care_reader.ts";
import {stagingPhotoHandler,cleanStagingPhotos} from './staging_photos.ts';

const staging = Deno.args.includes("--staging-local");
const photos = staging && Deno.args.includes('--staging-photos');
function stagingConfig(){return {allowedOrigins:'http://127.0.0.1:7357',
  supabaseUrl:'https://ekdijwnjkgvyruvsneqz.supabase.co',serviceKey:Deno.env.get('STAGING_SERVICE_ROLE_KEY')??''};}
const handle = async (request: Request) => {
  try {
    const config = staging ? stagingConfig() : settings((name) => Deno.env.get(name));
    if (staging && !config.serviceKey) throw new HttpError(503, "server_configuration_error");
    const rpc = databaseRpc(config);
    if(photos && new URL(request.url).pathname==='/garden-photos')return await stagingPhotoHandler(config,rpc)(request);
    return await apiHandler(config, staging ? stagingCareReader(config, rpc) : rpc, { staging })(request);
  } catch (error) {
    return failure(error, {});
  }
};

if (staging) {
  if(photos){
    let cleaning=false;
    setInterval(async()=>{
      if(cleaning)return;cleaning=true;
      try{const config=stagingConfig();await cleanStagingPhotos(config,databaseRpc(config));}
      catch{console.error('Staging photo cleanup remains queued for retry.');}
      finally{cleaning=false;}
    },60000);
  }
  Deno.serve({ hostname: "127.0.0.1", port: 8001 }, handle);
} else {
  Deno.serve(handle);
}
