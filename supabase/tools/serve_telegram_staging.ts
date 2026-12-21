// Local runner for the normal Flutter staging build. Never use a production token.
import { databaseRpc } from "../functions/_shared/backend.ts";
import { response } from "../functions/_shared/http.ts";
import { apiHandler } from "../functions/dampka-api/handler.ts";
import {
  cleanStagingPhotos,
  stagingPhotoHandler,
} from "../functions/dampka-api/staging_photos.ts";
import { createPlantLibraryBackend } from "../functions/plant-library/connection.ts";
import { authHandler } from "../functions/telegram-auth/handler.ts";
import { createStagingTelegramVerifier } from "./verify_staging_telegram.ts";

const localOrigin = "http://127.0.0.1:7357";
const allowedOrigin = Deno.env.get("STAGING_TELEGRAM_ORIGIN") || localOrigin;
const origin = new URL(allowedOrigin);
if (origin.origin !== allowedOrigin ||
  (allowedOrigin !== localOrigin && origin.protocol !== "https:") ||
  ["dampka.netlify.app", "kugffyrzcegwykinenjs.supabase.co", "t.me"].includes(origin.hostname)) {
  throw new Error("Use the local or a separate HTTPS staging origin.");
}

const config = {
  allowedOrigins: allowedOrigin,
  supabaseUrl: "https://ekdijwnjkgvyruvsneqz.supabase.co",
  serviceKey: Deno.env.get("STAGING_SERVICE_ROLE_KEY") ?? "",
};
const botId = Deno.env.get("STAGING_TELEGRAM_BOT_ID")?.trim();
const testerIds = Deno.env.get("STAGING_TELEGRAM_TEST_USER_IDS")?.split(",").map((id) => id.trim());
const verifyLaunch = botId || testerIds
  ? await createStagingTelegramVerifier(botId ?? "", testerIds ?? [])
  : undefined;
const rpc = databaseRpc(config);
const routes = new Map([
  ["/telegram-auth", authHandler(config, rpc, undefined, localOrigin, verifyLaunch)],
  ["/dampka-api", apiHandler(config, rpc, { staging: true })],
  ["/garden-photos", stagingPhotoHandler(config, rpc)],
  ["/plant-library", createPlantLibraryBackend(
    (name) => name === "APP_ALLOWED_ORIGINS" ? allowedOrigin : Deno.env.get(name),
    undefined,
    { staging: true, profiles: true },
  )],
]);

const build = new URL("../../build/capstone-staging-web/", import.meta.url);
const types: Record<string, string> = {
  html: "text/html; charset=utf-8",
  js: "application/javascript",
  json: "application/json",
  wasm: "application/wasm",
  png: "image/png",
  jpg: "image/jpeg",
  jpeg: "image/jpeg",
  webp: "image/webp",
  svg: "image/svg+xml",
  ttf: "font/ttf",
  otf: "font/otf",
  woff2: "font/woff2",
};
Deno.serve({ hostname: "127.0.0.1", port: 7357 }, async (request) => {
  const path = new URL(request.url).pathname;
  const handle = routes.get(path);
  if (handle) return handle(request);
  if (request.method !== "GET") return response({ error: "method_not_allowed" }, 405);
  const file = path === "/" ? "index.html" : path.slice(1);
  if (file.split("/").some((part) => !/^[A-Za-z0-9_-][A-Za-z0-9_.-]*$/.test(part))) {
    return response({ error: "not_found" }, 404);
  }
  try {
    return new Response(await Deno.readFile(new URL(file, build)), {
      headers: {
        "Cache-Control": "no-store",
        "X-Content-Type-Options": "nosniff",
        "Content-Type": types[file.split(".").at(-1) ?? ""] ?? "application/octet-stream",
      },
    });
  } catch {
    return response({ error: "not_found" }, 404);
  }
});

if (config.serviceKey) {
  let cleaning = false;
  setInterval(async () => {
    if (cleaning) return;
    cleaning = true;
    try {
      await cleanStagingPhotos(config, rpc);
    } catch {
      console.error("Staging photo cleanup remains queued for retry.");
    } finally {
      cleaning = false;
    }
  }, 60000);
}
