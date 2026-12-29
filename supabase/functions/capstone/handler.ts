import { timingSafeEqual } from "node:crypto";
import { databaseRpc, settings } from "../_shared/backend.ts";
import { failure, HttpError } from "../_shared/http.ts";
import { apiHandler } from "../dampka-api/handler.ts";
import { cleanStagingPhotos, productionPhotoStorage, stagingPhotoHandler } from "../dampka-api/staging_photos.ts";
import { createPlantLibraryBackend } from "../plant-library/connection.ts";
import { authHandler } from "../telegram-auth/handler.ts";
import { resolveCataloguePhoto } from "./catalogue_photos.ts";

const allowedOrigins = "https://dampka.netlify.app,https://panhamad1.github.io";
const tokenFormat = /^[A-Za-z0-9_-]{43}$/;

export function createCapstoneHandler(
  get: (name: string) => string | undefined,
  dependencies = { rpcFor: databaseRpc, storageFetch: fetch },
  library = createPlantLibraryBackend(
    (name) => name === "APP_ALLOWED_ORIGINS" ? allowedOrigins : get(name),
    undefined,
    { production: true, profiles: true, resolvePhoto: resolveCataloguePhoto() },
  ),
) {
  return async (request: Request) => {
    try {
      const route = /^\/(?:functions\/v1\/)?capstone\/(telegram-auth|plant-library|dampka-api|garden-photos|photo-cleanup)$/.exec(
        new URL(request.url).pathname,
      )?.[1];
      if (!route) throw new HttpError(404, "not_found");
      const config = { ...settings(get), allowedOrigins };
      if (config.supabaseUrl !== productionPhotoStorage.url || !config.serviceKey) {
        throw new HttpError(503, "server_configuration_error");
      }
      const rpc = dependencies.rpcFor(config);
      switch (route) {
        case "telegram-auth":
          return await authHandler(config, rpc, undefined, undefined, undefined, "dampka_stage")(request);
        case "plant-library":
          return await library(request);
        case "dampka-api":
          return await apiHandler(config, rpc, { fullGarden: true })(request);
        case "garden-photos":
          return await stagingPhotoHandler(config, rpc, dependencies.storageFetch, productionPhotoStorage)(request);
        case "photo-cleanup": {
          if (request.method !== "POST") throw new HttpError(405, "method_not_allowed");
          const expected = get("DAMPKA_PHOTO_CLEANUP_TOKEN") ?? "";
          const supplied = request.headers.get("x-dampka-cleanup-token") ?? "";
          const encoder = new TextEncoder();
          if (!tokenFormat.test(expected) || !tokenFormat.test(supplied) ||
              !timingSafeEqual(encoder.encode(expected), encoder.encode(supplied))) {
            throw new HttpError(401, "unauthorized");
          }
          await cleanStagingPhotos(config, rpc, dependencies.storageFetch, productionPhotoStorage);
          return new Response(null, { status: 204 });
        }
      }
      throw new HttpError(404, "not_found");
    } catch (error) {
      return failure(error, {});
    }
  };
}
