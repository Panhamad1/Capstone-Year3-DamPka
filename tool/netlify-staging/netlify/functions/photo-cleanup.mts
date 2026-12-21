import { databaseRpc } from "../../supabase/functions/_shared/backend.ts";
import { failure } from "../../supabase/functions/_shared/http.ts";
import { cleanStagingPhotos } from "../../supabase/functions/dampka-api/staging_photos.ts";
import { stagingSettings } from "../shared/staging.ts";

export default async function cleanup(): Promise<Response> {
  try {
    const settings = stagingSettings((name) => process.env[name]);
    await cleanStagingPhotos(settings, databaseRpc(settings));
    return new Response(null, { status: 204 });
  } catch (error) {
    return failure(error, {});
  }
}
