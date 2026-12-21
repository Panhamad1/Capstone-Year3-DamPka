import { HttpError } from "./http.ts";

export interface Settings {
  allowedOrigins: string;
  supabaseUrl: string;
  serviceKey: string;
  botToken?: string;
}

export type Rpc = (name: string, arguments_: Record<string, unknown>) => Promise<unknown>;

export function settings(get: (name: string) => string | undefined): Settings {
  let serviceKey = get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!serviceKey && get("SUPABASE_SECRET_KEYS")) {
    try {
      const keys = JSON.parse(get("SUPABASE_SECRET_KEYS")!);
      serviceKey = typeof keys.default === "string" ? keys.default : "";
    } catch {
      throw new HttpError(503, "server_configuration_error");
    }
  }
  return {
    allowedOrigins: get("APP_ALLOWED_ORIGINS") ?? "",
    supabaseUrl: get("SUPABASE_URL") ?? "",
    serviceKey,
    botToken: get("TELEGRAM_BOT_TOKEN"),
  };
}

// Credentials are read only by the server entrypoints. Never forward a client
// Authorization header to a privileged database request.
export function databaseRpc(config: Settings): Rpc {
  return async (name, arguments_) => {
    if (!config.serviceKey || !config.supabaseUrl) {
      throw new HttpError(503, "server_configuration_error");
    }
    const result = await fetch(`${config.supabaseUrl}/rest/v1/rpc/${name}`, {
      method: "POST",
      headers: {
        apikey: config.serviceKey,
        // Legacy service-role keys are JWTs. New secret keys belong only in apikey.
        ...(config.serviceKey.startsWith("sb_secret_") ? {} : {
          Authorization: `Bearer ${config.serviceKey}`,
        }),
        "Content-Type": "application/json",
      },
      body: JSON.stringify(arguments_),
      signal: AbortSignal.timeout(10000),
    });
    if (!result.ok) throw new HttpError(503, "database_unavailable");
    if (result.status === 204) return null;
    return result.json();
  };
}
