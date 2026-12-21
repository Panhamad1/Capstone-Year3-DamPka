import { newSessionToken, sha256 } from "../_shared/crypto.ts";
import type { Rpc, Settings } from "../_shared/backend.ts";
import { cors, failure, HttpError, readJson, response } from "../_shared/http.ts";
import { verifyTelegram } from "../_shared/telegram.ts";

type LaunchVerifier = (initData: unknown, nowSeconds: number) => ReturnType<typeof verifyTelegram>;

export function authHandler(
  config: Settings,
  rpc: Rpc,
  now = () => Date.now(),
  localOrigin?: string,
  verifyLaunch?: LaunchVerifier,
  rejectedStartParam?: string,
) {
  const botToken = config.botToken;
  const verifier = verifyLaunch ?? (botToken
    ? (initData: unknown, nowSeconds: number) => verifyTelegram(initData, botToken, nowSeconds)
    : undefined);
  return async (request: Request): Promise<Response> => {
    let headers: Record<string, string> = {};
    try {
      headers = cors(request, config.allowedOrigins, localOrigin);
      if (request.method === "OPTIONS") return new Response(null, { status: 204, headers });
      if (request.method !== "POST") throw new HttpError(405, "method_not_allowed");
      const body = await readJson(request);
      if (Object.keys(body).some((key) => key !== "initData")) throw new HttpError(400, "invalid_request");
      if (!verifier || !config.serviceKey || !config.supabaseUrl) {
        throw new HttpError(503, "server_configuration_error");
      }
      const identity = await verifier(body.initData, Math.floor(now() / 1000));
      if (rejectedStartParam && typeof body.initData === "string" &&
          new URLSearchParams(body.initData).get("start_param") === rejectedStartParam) {
        throw new HttpError(401, "invalid_or_expired_telegram_data");
      }
      const token = newSessionToken();
      const result = await rpc("issue_telegram_session", {
        p_telegram_user_id: identity.telegramUserId,
        p_display_name: identity.displayName,
        p_launch_hash: identity.launchHash,
        p_token_hash: await sha256(token),
        p_auth_date: identity.authDate,
      }) as Record<string, unknown>;
      if (result.error === "launch_already_used") throw new HttpError(409, "launch_already_used");
      if (result.error === "session_rate_limited") throw new HttpError(429, "session_rate_limited");
      if (result.error === "invalid_telegram_data") throw new HttpError(401, "invalid_or_expired_telegram_data");
      if (result.error || typeof result.user_id !== "string" || typeof result.expires_at !== "string") {
        throw new HttpError(503, "session_creation_failed");
      }
      return response({
        success: true,
        session_token: token,
        expires_at: result.expires_at,
        user: { user_id: result.user_id, display_name: identity.displayName },
      }, 200, headers);
    } catch (error) {
      return failure(error, headers);
    }
  };
}
