import { databaseRpc, settings } from "../_shared/backend.ts";
import { failure } from "../_shared/http.ts";
import { authHandler } from "./handler.ts";

Deno.serve(async (request: Request) => {
  try {
    const config = settings((name) => Deno.env.get(name));
    return await authHandler(config, databaseRpc(config))(request);
  } catch (error) {
    return failure(error, {});
  }
});
