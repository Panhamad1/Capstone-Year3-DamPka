import { databaseRpc } from "../../supabase/functions/_shared/backend.ts";
import { failure, HttpError } from "../../supabase/functions/_shared/http.ts";
import { apiHandler } from "../../supabase/functions/dampka-api/handler.ts";
import { createPlantLibraryBackend } from "../../supabase/functions/plant-library/connection.ts";
import { authHandler } from "../../supabase/functions/telegram-auth/handler.ts";
import { productionOrigin, productionSettings } from "../shared/production.ts";

export const config = { path: ["/telegram-auth", "/plant-library", "/dampka-api"] };

const get = (name: string) => process.env[name];
const library = createPlantLibraryBackend(get, undefined, { production: true, profiles: true });

export default async function handle(request: Request) {
  try {
    const settings = productionSettings(get);
    const url = new URL(request.url);
    if (url.origin !== productionOrigin) throw new HttpError(403, "origin_not_allowed");
    const rpc = databaseRpc(settings);
    switch (url.pathname) {
      case "/telegram-auth": return await authHandler(settings, rpc, undefined, undefined, undefined, "dampka_stage")(request);
      case "/plant-library": return await library(request);
      case "/dampka-api": return await apiHandler(settings, rpc, { fullGarden: true })(request);
      default: throw new HttpError(404, "not_found");
    }
  } catch (error) {
    return failure(error, {});
  }
}
