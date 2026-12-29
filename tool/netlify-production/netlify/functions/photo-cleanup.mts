import { databaseRpc } from "../../supabase/functions/_shared/backend.ts";
import { failure, HttpError } from "../../supabase/functions/_shared/http.ts";
import { cleanStagingPhotos, productionPhotoStorage } from "../../supabase/functions/dampka-api/staging_photos.ts";
import { productionSettings } from "../shared/production.ts";

export default async function cleanup(request: Request) {
  try {
    if (request.method !== "POST") throw new HttpError(405, "method_not_allowed");
    const settings = productionSettings((name) => process.env[name]);
    await cleanStagingPhotos(settings, databaseRpc(settings), fetch, productionPhotoStorage);
    return new Response(null, { status: 204 });
  } catch (error) {
    return failure(error, {});
  }
}
