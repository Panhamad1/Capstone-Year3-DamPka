import { cors, failure, HttpError, readJson, response } from "../_shared/http.ts";
import {
  parsePlantLibraryRequest,
  plantLibraryCategories,
  plantLibraryDifficulties,
} from "../_shared/plant_library_request.ts";
import type { PlantLibraryRequest } from "../_shared/plant_library_request.ts";
import {catalogueProfile} from './profile.ts';

// This is a public DTO contract, not a database schema. The future trusted
// reader must enforce publication/photo eligibility before returning data.
export type PlantLibraryReader = (request: PlantLibraryRequest, plantId?: string) => Promise<unknown>;

function object(value: unknown): Record<string, unknown> {
  if (value === null || typeof value !== "object" || Array.isArray(value)) throw new Error("invalid_read");
  return value as Record<string, unknown>;
}

function text(row: Record<string, unknown>, key: string): string {
  const value = row[key];
  if (typeof value !== "string" || !value.trim()) throw new Error("invalid_read");
  return value;
}

function nullableText(row: Record<string, unknown>, key: string): string | null {
  if (!Object.hasOwn(row, key) || (row[key] !== null && typeof row[key] !== "string")) {
    throw new Error("invalid_read");
  }
  return row[key] as string | null;
}

function https(row: Record<string, unknown>, key: string): string {
  const value = text(row, key);
  const url = new URL(value);
  if (url.protocol !== "https:" || !url.hostname || url.username || url.password || /\s/.test(value)) {
    throw new Error("invalid_read");
  }
  return value;
}

function publicImage(value: unknown): Record<string, unknown> | null {
  if (value === null) return null;
  const row = object(value);
  const id = text(row, "photo_id");
  if (!/^[1-9][0-9]*$/.test(id) || id.length > 19 || BigInt(id) > 9223372036854775807n) {
    throw new Error("invalid_read");
  }
  return {
    photo_id: id,
    url: https(row, "url"),
    creator: text(row, "creator"),
    licence: text(row, "licence"),
    source_page_url: https(row, "source_page_url"),
    ...(Object.hasOwn(row, "caption") ? {caption: text(row, "caption")} : {}),
  };
}

function publicPlant(value: unknown, request: PlantLibraryRequest): Record<string, unknown> {
  const row = object(value);
  const category = text(row, "category");
  const difficulty = nullableText(row, "difficulty");
  if (!plantLibraryCategories.includes(category) ||
      (difficulty !== null && !plantLibraryDifficulties.includes(difficulty)) ||
      (request.category !== null && request.category !== category) ||
      (request.difficulty !== null && request.difficulty !== difficulty)) throw new Error("invalid_read");
  // Explicit projection: never serialize raw reader/database rows.
  return {
    plant_id: text(row, "plant_id"),
    common_name: text(row, "common_name"),
    scientific_name: text(row, "scientific_name"),
    category,
    difficulty,
    accepted_name_or_alias: nullableText(row, "accepted_name_or_alias"),
    khmer_name: nullableText(row, "khmer_name"),
    image: publicImage(row.image),
  };
}

function publicPage(value: unknown, request: PlantLibraryRequest) {
  const page = object(value);
  const total = page.total_matches;
  if (typeof page.catalogue_available !== "boolean" || !Array.isArray(page.plants) ||
      typeof total !== "number" || !Number.isSafeInteger(total) || total < 0 ||
      (!page.catalogue_available && total !== 0)) throw new Error("invalid_read");
  const remaining = Math.max(0, total - request.offset);
  if (page.plants.length !== Math.min(remaining, request.limit)) throw new Error("invalid_read");
  const plants = page.plants.map((row) => publicPlant(row, request));
  for (let i = 1; i < plants.length; i++) {
    if ((plants[i - 1].plant_id as string) >= (plants[i].plant_id as string)) throw new Error("invalid_read");
  }
  return {
    plants,
    catalogue_available: page.catalogue_available,
    total_matches: total,
    limit: request.limit,
    offset: request.offset,
    next_offset: remaining > request.limit ? request.offset + request.limit : null,
  };
}

function publicDetails(value: unknown) {
  const row = object(value);
  const stages = row.growth_stage_ids;
  const items = row.care_items;
  if (!Array.isArray(items) || !Array.isArray(stages) ||
      !stages.every((stage) => ["YOUNG", "ACTIVE", "FLOWER_HARVEST", "SLOW_REST"].includes(stage)) ||
      new Set(stages).size !== stages.length) throw new Error("invalid_read");
  const stagePhotos = row.stage_photos;
  if (Object.hasOwn(row, "stage_photos") &&
      (!Array.isArray(stagePhotos) || stagePhotos.length > 24)) throw new Error("invalid_read");
  return {
    care_items: items.map((item) => {
      const care = object(item);
      const type = text(care, "item_type");
      if (!["Start step", "Care task", "Milestone", "Warning sign"].includes(type)) {
        throw new Error("invalid_read");
      }
      return { item_type: type, description: text(care, "description") };
    }),
    growth_stage_ids: stages,
    ...(Array.isArray(stagePhotos) ? {
      stage_photos: stagePhotos.map((value) => {
        const photo = object(value);
        const stageId = text(photo, "stage_id");
        const image = publicImage(photo.image);
        if (!stages.includes(stageId) || !image) throw new Error("invalid_read");
        return {stage_id: stageId, image};
      }),
    } : {}),
    ...(Object.hasOwn(row,'profile')?{profile:catalogueProfile(row.profile)}:{}),
  };
}

/** Public catalogue orchestration; private session operations are separate. */
export function plantLibraryHandler(config: { allowedOrigins: string; localOrigin?: string; enableDetails?: boolean }, read: PlantLibraryReader) {
  return async (request: Request): Promise<Response> => {
    let headers: Record<string, string> = {};
    try {
      headers = cors(request, config.allowedOrigins, config.localOrigin);
      if (request.method === "OPTIONS") return new Response(null, { status: 204, headers });
      if (request.method !== "POST") {
        headers.Allow = "POST, OPTIONS";
        throw new HttpError(405, "method_not_allowed");
      }
      const body = await readJson(request);
      let plantId: string | undefined;
      if (config.enableDetails && body.action === "detail") {
        if (Object.keys(body).length !== 2 || typeof body.plant_id !== "string" ||
            !/^[A-Za-z0-9][A-Za-z0-9_-]{0,79}$/.test(body.plant_id)) {
          throw new HttpError(400, "invalid_request");
        }
        plantId = body.plant_id;
      }
      const input = parsePlantLibraryRequest(plantId === undefined ? body : {
        action: "list", query: "", category: null, difficulty: null, limit: 1, offset: 0,
      });
      let result: Response;
      let detailMissing = false;
      try {
        const raw = await (plantId === undefined ? read(input) : read(input, plantId));
        const data = publicPage(raw, input);
        if (plantId !== undefined) {
          const plants = data.plants;
          if (data.total_matches > 1 || plants.some((plant) => plant.plant_id !== plantId)) {
            throw new Error("invalid_read");
          }
          detailMissing = plants.length === 0;
        }
        const details = plantId !== undefined && !detailMissing ? publicDetails(raw) : {};
        result = response({ success: true, data: { ...data, ...details } }, 200, headers);
        // Same response-size ceiling as Flutter's HTTP adapter.
        if (new TextEncoder().encode(await result.clone().text()).length > 1024 * 1024) {
          throw new Error("invalid_read");
        }
      } catch {
        // Reader exceptions may contain SQL, private rows or credentials.
        // Never forward them (including arbitrary HttpError codes) or fake success.
        throw new HttpError(503, "catalogue_unavailable");
      }
      if (detailMissing) throw new HttpError(404, "plant_not_found");
      return result;
    } catch (error) {
      return failure(error, headers);
    }
  };
}
