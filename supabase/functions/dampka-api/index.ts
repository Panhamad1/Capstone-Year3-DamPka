import { databaseRpc, settings } from "../_shared/backend.ts";
import { failure } from "../_shared/http.ts";
import { apiHandler } from "./handler.ts";

Deno.serve(async (request: Request) => {
  try {
    const config = settings((name) => Deno.env.get(name));
    return await apiHandler(config, databaseRpc(config))(request);
  } catch (error) {
    return failure(error, {});
  }
});
