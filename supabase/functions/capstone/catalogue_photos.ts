import type { ReferencePhotoResolver } from "../plant-library/reader.ts";
import { productionPhotoStorage } from "../dampka-api/staging_photos.ts";

export const publicCatalogueBucket = "dampka-catalogue-images";
const allowedTypes = new Set(["image/jpeg", "image/png", "image/webp"]);

export function resolveCataloguePhoto(
  request: typeof fetch = fetch,
  projectUrl = productionPhotoStorage.url,
): ReferencePhotoResolver {
  return async ({ bucket, path }) => {
    const segments = path.split("/");
    if (bucket !== publicCatalogueBucket || path.length > 512 ||
        !/\.(?:jpe?g|png|webp)$/i.test(path) ||
        segments.some((segment) => !/^[A-Za-z0-9_-][A-Za-z0-9._-]*$/.test(segment))) return null;
    const url = `${projectUrl}/storage/v1/object/public/${bucket}/${segments.map(encodeURIComponent).join("/")}`;
    try {
      const response = await request(url, { method: "HEAD", redirect: "error", signal: AbortSignal.timeout(3000) });
      const type = response.headers.get("content-type")?.split(";")[0].trim() ?? "";
      return response.ok && allowedTypes.has(type) ? url : null;
    } catch {
      return null;
    }
  };
}
