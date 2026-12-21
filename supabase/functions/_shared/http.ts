export class HttpError extends Error {
  status: number;
  code: string;

  constructor(status: number, code: string) {
    super(code);
    this.status = status;
    this.code = code;
  }
}

export function response(body: unknown, status = 200, headers: HeadersInit = {}): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store",
      "X-Content-Type-Options": "nosniff",
      ...headers,
    },
  });
}

export function cors(request: Request, configuredOrigins: string, localOrigin?: string): Record<string, string> {
  const origins = configuredOrigins.split(",").map((value) => value.trim()).filter(Boolean);
  if (origins.length === 0 || origins.some((origin) => {
    try {
      const url = new URL(origin);
      return (url.protocol !== "https:" && origin !== localOrigin) || url.origin !== origin;
    } catch {
      return true;
    }
  })) {
    throw new HttpError(503, "server_configuration_error");
  }
  const origin = request.headers.get("origin");
  if (origin !== null && !origins.includes(origin)) {
    throw new HttpError(403, "origin_not_allowed");
  }
  const headers: Record<string, string> = {
    "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
  };
  if (origin !== null) headers["Access-Control-Allow-Origin"] = origin;
  return headers;
}

// Read the stream with a byte limit, including when Content-Length is absent.
export async function readJson(request: Request, maxBytes = 16384): Promise<Record<string, unknown>> {
  if (request.headers.get("content-type")?.split(";")[0].trim().toLowerCase() !== "application/json") {
    throw new HttpError(415, "json_required");
  }
  const declaredLength = request.headers.get("content-length");
  if (declaredLength !== null && (!/^\d+$/.test(declaredLength) || Number(declaredLength) > maxBytes)) {
    throw new HttpError(413, "request_too_large");
  }
  if (!request.body) throw new HttpError(400, "invalid_request");
  const reader = request.body.getReader();
  const chunks: Uint8Array[] = [];
  let length = 0;
  try {
    while (true) {
      const part = await reader.read();
      if (part.done) break;
      length += part.value.length;
      if (length > maxBytes) {
        await reader.cancel();
        throw new HttpError(413, "request_too_large");
      }
      chunks.push(part.value);
    }
  } finally {
    reader.releaseLock();
  }
  const bytes = new Uint8Array(length);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.length;
  }
  try {
    const body = JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(bytes));
    if (body === null || typeof body !== "object" || Array.isArray(body)) {
      throw new Error("object_required");
    }
    return body;
  } catch {
    throw new HttpError(400, "invalid_request");
  }
}

export function failure(error: unknown, headers: Record<string, string>): Response {
  if (error instanceof HttpError) return response({ error: error.code }, error.status, headers);
  // Never serialize an exception or request payload into logs or responses.
  console.error("request_failed");
  return response({ error: "server_error" }, 500, headers);
}
