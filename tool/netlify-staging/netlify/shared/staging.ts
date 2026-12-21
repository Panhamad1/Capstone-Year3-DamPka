import { HttpError } from "../../supabase/functions/_shared/http.ts";

export function stagingSettings(get: (name: string) => string | undefined) {
  const origin = get("STAGING_TELEGRAM_ORIGIN") ?? "";
  const siteUrl = get("URL");
  const serviceKey = get("STAGING_SERVICE_ROLE_KEY") ?? "";
  // Bind this package to a separate Netlify hostname, never to the live site.
  if (!/^https:\/\/[a-z0-9-]+\.netlify\.app$/.test(origin) ||
      origin === "https://dampka.netlify.app" || siteUrl?.replace(/\/$/, "") !== origin || !serviceKey) {
    throw new HttpError(503, "server_configuration_error");
  }
  return {
    allowedOrigins: origin,
    supabaseUrl: "https://ekdijwnjkgvyruvsneqz.supabase.co",
    serviceKey,
  };
}
