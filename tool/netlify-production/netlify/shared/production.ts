import { settings } from "../../supabase/functions/_shared/backend.ts";
import { HttpError } from "../../supabase/functions/_shared/http.ts";
import { productionPhotoStorage } from "../../supabase/functions/dampka-api/staging_photos.ts";

export const productionOrigin = "https://dampka.netlify.app";

export function productionSettings(get: (name: string) => string | undefined) {
  const config = settings(get);
  if (get("DAMPKA_PRODUCTION_ENABLED") !== "true" ||
      get("DAMPKA_PRODUCTION_SITE_ID")?.trim() !== get("SITE_ID") || !get("SITE_ID") ||
      config.allowedOrigins !== productionOrigin ||
      config.supabaseUrl !== productionPhotoStorage.url || !config.serviceKey) {
    throw new HttpError(503, "server_configuration_error");
  }
  return config;
}
