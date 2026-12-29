import { databaseRpc } from "../../supabase/functions/_shared/backend.ts";
import { failure, HttpError } from "../../supabase/functions/_shared/http.ts";
import { productionPhotoStorage, stagingPhotoHandler } from "../../supabase/functions/dampka-api/staging_photos.ts";
import { productionOrigin, productionSettings } from "../shared/production.ts";

declare const Netlify: { env: { get(name: string): string | undefined } };
export const config = { path: "/garden-photos" };

export default async function handle(request: Request, context: { site: { id: string } }) {
  try {
    const settings = productionSettings((name) => name === "SITE_ID" ? context.site.id : Netlify.env.get(name));
    if (new URL(request.url).origin !== productionOrigin) throw new HttpError(403, "origin_not_allowed");
    return await stagingPhotoHandler(settings, databaseRpc(settings), fetch, productionPhotoStorage)(request);
  } catch (error) {
    return failure(error, {});
  }
}
