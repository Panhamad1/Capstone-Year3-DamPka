import { databaseRpc } from "../../supabase/functions/_shared/backend.ts";
import { failure, HttpError } from "../../supabase/functions/_shared/http.ts";
import { stagingPhotoHandler } from "../../supabase/functions/dampka-api/staging_photos.ts";
import { stagingSettings } from "../shared/staging.ts";

declare const Netlify: { env: { get(name: string): string | undefined } };
export const config = { path: "/garden-photos" };
const stagingSiteId = "0c8d1bb5-a851-46a4-a879-46b16ec5910d";
const stagingOrigin = "https://dampka-staging.netlify.app";

export default async function handle(request: Request, context: { site: { id?: string } }): Promise<Response> {
  try {
    // The Edge runtime's site URL can differ from the request's public URL.
    // Bind the private handler to the staging project ID and public origin.
    if (context.site.id !== stagingSiteId) throw new HttpError(503, "server_configuration_error");
    const settings = stagingSettings((name) => name === "URL" ? stagingOrigin : Netlify.env.get(name));
    if (new URL(request.url).origin !== settings.allowedOrigins) {
      throw new HttpError(403, "origin_not_allowed");
    }
    return await stagingPhotoHandler(settings, databaseRpc(settings))(request);
  } catch (error) {
    return failure(error, {});
  }
}
