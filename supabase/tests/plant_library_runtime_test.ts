import { createPlantLibraryBackend } from "../functions/plant-library/connection.ts";

Deno.test("Library serves real loopback HTTP without database credentials", async () => {
  const controller = new AbortController();
  const origin = "https://dampka.netlify.app";
  const handler = createPlantLibraryBackend((name) =>
    name === "APP_ALLOWED_ORIGINS" ? origin : undefined
  );
  const server = Deno.serve({
    hostname: "127.0.0.1",
    port: 0,
    signal: controller.signal,
    onListen: () => {},
  }, handler);
  const url = `http://127.0.0.1:${server.addr.port}/`;
  try {
    const preflight = await fetch(url, {
      method: "OPTIONS",
      headers: { origin },
    });
    if (
      preflight.status !== 204 ||
      preflight.headers.get("access-control-allow-origin") !== origin
    ) {
      throw new Error("Preflight failed");
    }
    await preflight.arrayBuffer();
    const input = {
      action: "list",
      query: "",
      category: null,
      difficulty: null,
      limit: 20,
      offset: 0,
    };
    for (
      const [body, requestOrigin, status, code] of [
        [input, origin, 503, "catalogue_unavailable"],
        [{ ...input, limit: 51 }, origin, 400, "invalid_request"],
        [input, "https://other.invalid", 403, "origin_not_allowed"],
      ] as const
    ) {
      const response = await fetch(url, {
        method: "POST",
        headers: { origin: requestOrigin, "content-type": "application/json" },
        body: JSON.stringify(body),
      });
      const result = await response.json();
      if (
        response.status !== status || result.error !== code ||
        response.headers.get("cache-control") !== "no-store"
      ) {
        throw new Error("Unexpected HTTP error contract");
      }
    }
  } finally {
    controller.abort();
    await server.finished;
  }
});
