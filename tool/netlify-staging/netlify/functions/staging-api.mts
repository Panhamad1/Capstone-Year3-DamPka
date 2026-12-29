import { databaseRpc } from "../../supabase/functions/_shared/backend.ts";
import { failure, HttpError, readJson } from "../../supabase/functions/_shared/http.ts";
import { apiHandler } from "../../supabase/functions/dampka-api/handler.ts";
import { createPlantLibraryBackend } from "../../supabase/functions/plant-library/connection.ts";
import { resolveCataloguePhoto } from "../../supabase/functions/capstone/catalogue_photos.ts";
import { authHandler } from "../../supabase/functions/telegram-auth/handler.ts";
import { createStagingTelegramVerifier } from "../../supabase/tools/verify_staging_telegram.ts";
import { stagingSettings } from "../shared/staging.ts";

export const config = { path: ["/telegram-auth", "/plant-library", "/dampka-api", "/staging-launch-status"] };
const get = (name: string) => process.env[name];
const launchStates = new Set(["url_data", "sdk_data", "telegram_without_data", "browser_without_data"]);

function routes() {
  const settings = stagingSettings(get);
  const rpc = databaseRpc(settings);
  let auth: Promise<ReturnType<typeof authHandler>> | undefined;
  return new Map([
    ["/staging-launch-status", async (request: Request) => {
      if (request.method !== "POST") throw new HttpError(405, "method_not_allowed");
      if (request.headers.get("origin") !== settings.allowedOrigins) {
        throw new HttpError(403, "origin_not_allowed");
      }
      const body = await readJson(request, 128);
      if (Object.keys(body).length !== 1 || typeof body.state !== "string" || !launchStates.has(body.state)) {
        throw new HttpError(400, "invalid_request");
      }
      console.info(`staging_telegram_launch ${body.state}`);
      return new Response(null, { status: 204, headers: { "Cache-Control": "no-store" } });
    }],
    ["/telegram-auth", async (request: Request) => {
      try {
        auth ??= createStagingTelegramVerifier(
          get("STAGING_TELEGRAM_BOT_ID")?.trim() ?? "",
          (get("STAGING_TELEGRAM_TEST_USER_IDS") ?? "").split(",").map((id) => id.trim()),
        ).then((verify) => authHandler(settings, rpc, undefined, undefined, verify));
        return await (await auth)(request);
      } catch {
        auth = undefined;
        return failure(new HttpError(503, "server_configuration_error"), {});
      }
    }],
    ["/dampka-api", apiHandler(settings, rpc, { staging: true })],
    ["/plant-library", createPlantLibraryBackend(
      (name) => name === "APP_ALLOWED_ORIGINS" ? settings.allowedOrigins : get(name),
      undefined,
      { staging: true, profiles: true, resolvePhoto: resolveCataloguePhoto(fetch, settings.supabaseUrl) },
    )],
  ]);
}

let prepared: ReturnType<typeof routes> | undefined;
export default async function handle(request: Request): Promise<Response> {
  try {
    const settings = stagingSettings(get);
    const url = new URL(request.url);
    if (url.origin !== settings.allowedOrigins) return failure(new HttpError(403, "origin_not_allowed"), {});
    const handlers = prepared ??= routes();
    const handler = handlers.get(url.pathname);
    if (!handler) return failure(new HttpError(404, "not_found"), {});
    const result = await handler(request);
    if (url.pathname === "/telegram-auth" && request.method === "POST") {
      // Never log the Telegram launch, user data, or the issued session token.
      let reason = "verified";
      if (!result.ok) {
        const body = await result.clone().json().catch(() => null);
        reason = typeof body?.error === "string" && /^[a-z_]{1,48}$/.test(body.error)
          ? body.error : "unexpected_response";
      }
      console.info(`staging_telegram_auth ${result.status} ${reason}`);
    }
    return result;
  } catch (error) {
    return failure(error, {});
  }
}
