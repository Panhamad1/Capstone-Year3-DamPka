import type { Rpc, Settings } from "../_shared/backend.ts";
import { sha256 } from "../_shared/crypto.ts";
import { cors, failure, HttpError, readJson, response } from "../_shared/http.ts";

const actions = new Set(["session.status", "session.logout", "session.logout_all", "gardens.list", "gardens.get"]);
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function apiHandler(config: Settings, rpc: Rpc) {
  return async (request: Request): Promise<Response> => {
    let headers: Record<string, string> = {};
    try {
      headers = cors(request, config.allowedOrigins);
      if (request.method === "OPTIONS") return new Response(null, { status: 204, headers });
      if (request.method !== "POST") throw new HttpError(405, "method_not_allowed");
      const authorization = request.headers.get("authorization") ?? "";
      // 32 random bytes encoded as unpadded base64url always occupy 43 characters.
      const match = /^Bearer ([A-Za-z0-9_-]{43})$/i.exec(authorization);
      if (!match) throw new HttpError(401, "invalid_session");
      const body = await readJson(request);
      if (typeof body.action !== "string" || !actions.has(body.action)) {
        throw new HttpError(400, "unsupported_action");
      }
      const allowedKeys = body.action === "gardens.get" ? ["action", "garden_entry_id"] : ["action"];
      if (Object.keys(body).some((key) => !allowedKeys.includes(key))) {
        throw new HttpError(400, "invalid_request");
      }
      if (body.action === "gardens.get" &&
          (typeof body.garden_entry_id !== "string" || !uuid.test(body.garden_entry_id))) {
        throw new HttpError(400, "invalid_request");
      }
      const result = await rpc("app_session_action", {
        p_token_hash: await sha256(match[1]),
        p_action: body.action,
        p_garden_entry_id: body.garden_entry_id ?? null,
      }) as Record<string, unknown>;
      if (result.error === "invalid_session") throw new HttpError(401, "invalid_session");
      if (result.error === "not_found") throw new HttpError(404, "not_found");
      if (result.error) throw new HttpError(503, "operation_failed");
      return response(result, 200, headers);
    } catch (error) {
      return failure(error, headers);
    }
  };
}
