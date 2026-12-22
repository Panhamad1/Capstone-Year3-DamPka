import { HttpError } from "../_shared/http.ts";
import {
  parsePlantLibraryRequest,
  plantLibraryCategories,
  plantLibraryDifficulties,
} from "../_shared/plant_library_request.ts";
import type { PlantLibraryReader } from "./handler.ts";
import {catalogueProfile} from './profile.ts';

// A connection adapter must execute this statement with bound values, never
// interpolate them. No connection/credentials or live RPC is created here.
export type CatalogueSelect = (sql: string, values: readonly unknown[]) => Promise<unknown>;
export type ReferencePhotoResolver = (
  reference: Readonly<{ bucket: string; path: string }>,
) => Promise<string | null>;

export const catalogueSelect = `
WITH eligible AS (
  SELECT plant_id, common_name, scientific_name, accepted_name_or_alias,
         khmer_name, category, difficulty, is_published, research_status
  FROM public.plants
  WHERE is_published = true AND research_status = 'VERIFIED'
), matching AS (
  SELECT * FROM eligible
  WHERE ($2::text IS NULL OR category = $2::text)
    AND ($3::text IS NULL OR difficulty = $3::text)
    AND ($1::text = '' OR
      strpos(lower(common_name), lower($1::text)) > 0 OR
      strpos(lower(scientific_name), lower($1::text)) > 0 OR
      strpos(lower(coalesce(accepted_name_or_alias, '')), lower($1::text)) > 0 OR
      strpos(lower(coalesce(khmer_name, '')), lower($1::text)) > 0)
), paged AS (
  SELECT * FROM matching
  ORDER BY plant_id COLLATE "C"
  LIMIT $4::integer OFFSET $5::bigint
)
SELECT EXISTS(SELECT 1 FROM eligible) AS catalogue_available,
       (SELECT count(*)::text FROM matching) AS total_matches,
       coalesce((
         SELECT jsonb_agg(to_jsonb(card) ORDER BY card.plant_id COLLATE "C")
         FROM (
           SELECT p.*, (
             SELECT to_jsonb(photo) FROM (
               SELECT ph.photo_id::text AS photo_id, ph.plant_id,
                      ph.is_approved_for_publication, ph.research_status, ph.photo_role,
                      ph.storage_bucket, ph.storage_path, ph.creator, ph.licence,
                      ph.source_page_url
               FROM public.plant_photos ph
               WHERE ph.plant_id = p.plant_id
                 AND ph.is_approved_for_publication = true
                 AND ph.research_status = 'VERIFIED' AND ph.photo_role = 'PRIMARY'
                 AND nullif(btrim(ph.storage_bucket), '') IS NOT NULL
                 AND nullif(btrim(ph.storage_path), '') IS NOT NULL
                 AND nullif(btrim(ph.creator), '') IS NOT NULL
                 AND nullif(btrim(ph.licence), '') IS NOT NULL
                 AND nullif(btrim(ph.source_page_url), '') IS NOT NULL
               ORDER BY ph.photo_id LIMIT 1
             ) photo
           ) AS reference_photo
           FROM paged p
         ) card
       ), '[]'::jsonb) AS plants
`;

// Use the same published rows and photo rules for details and list results.
export const catalogueDetailSelect = catalogueSelect.replace(
  "WHERE ($2::text IS NULL",
  "WHERE plant_id = $6::text AND ($2::text IS NULL",
) + `,
  coalesce((
    SELECT jsonb_agg(jsonb_build_object('item_type', c.item_type, 'description', c.description)
      ORDER BY c.sequence, c.template_item_id)
    FROM public.plant_care_templates c JOIN paged p USING (plant_id)
  ), '[]'::jsonb) AS care_items,
  coalesce((
    SELECT jsonb_agg(s.stage_id ORDER BY s.sort_order) FROM public.plant_growth_stage_care m
    JOIN paged p USING (plant_id) JOIN public.growth_stages s USING (stage_id)
  ), '[]'::jsonb) AS growth_stage_ids
`;
export const catalogueProfileDetailSelect=catalogueDetailSelect+`,
  (SELECT profile_content FROM public.plant_catalogue_profiles f JOIN paged p USING(plant_id)) AS profile
`;
// Hosted galleries exclude the synthetic fixtures before counting and paging.
const withPhotoCaption = (statement: string) =>
  statement
    .replace("WHERE is_published = true", "WHERE plant_id NOT IN ('A','B','C','D') AND is_published = true")
    .replace("ph.source_page_url", "ph.source_page_url, ph.visible_subject");
export const catalogueProductionSelect = withPhotoCaption(catalogueSelect);
export const catalogueProductionDetailSelect = withPhotoCaption(catalogueProfileDetailSelect) + `,
  coalesce((
    SELECT jsonb_agg(to_jsonb(photo) ORDER BY photo.photo_id::bigint)
    FROM (
      SELECT ph.photo_id::text AS photo_id, ph.plant_id, ph.stage_id,
             ph.is_approved_for_publication, ph.research_status, ph.photo_role,
             ph.storage_bucket, ph.storage_path, ph.creator, ph.licence,
             ph.source_page_url, ph.visible_subject
      FROM public.plant_photos ph JOIN paged p USING (plant_id)
      JOIN public.plant_growth_stage_care g USING (plant_id, stage_id)
      WHERE ph.photo_role = 'STAGE_REFERENCE'
        AND ph.is_approved_for_publication AND ph.research_status = 'VERIFIED'
        AND ph.storage_bucket = 'dampka-catalogue-images'
      ORDER BY ph.photo_id LIMIT 24
    ) photo
  ), '[]'::jsonb) AS stage_reference_photos
`;

function row(value: unknown): Record<string, unknown> {
  if (value === null || typeof value !== "object" || Array.isArray(value)) throw new Error("invalid_result");
  return value as Record<string, unknown>;
}
function nonblank(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}
function https(value: unknown): value is string {
  if (!nonblank(value) || /\s/.test(value)) return false;
  try {
    const url = new URL(value);
    return url.protocol === "https:" && !!url.hostname && !url.username && !url.password;
  } catch { return false; }
}

async function image(value: unknown, plantId: string, resolve: ReferencePhotoResolver,
  role: "PRIMARY" | "STAGE_REFERENCE" = "PRIMARY") {
  if (value === null || typeof value !== "object" || Array.isArray(value)) return null;
  const photo = value as Record<string, unknown>;
  const id = photo.photo_id;
  if (photo.plant_id !== plantId || photo.is_approved_for_publication !== true ||
      photo.research_status !== "VERIFIED" || photo.photo_role !== role ||
      typeof id !== "string" || !/^[1-9][0-9]*$/.test(id) || id.length > 19 ||
      BigInt(id) > 9223372036854775807n || !nonblank(photo.storage_bucket) ||
      !nonblank(photo.storage_path) || !nonblank(photo.creator) ||
      !nonblank(photo.licence) || !https(photo.source_page_url)) return null;
  // The trusted resolver must verify file existence and suitable access.
  // Null means no usable file; unexpected resolver failures are read errors.
  const url = await resolve(Object.freeze({ bucket: photo.storage_bucket, path: photo.storage_path }));
  if (!https(url)) return null;
  return { photo_id: id, url, creator: photo.creator, licence: photo.licence,
    source_page_url: photo.source_page_url,
    ...(nonblank(photo.visible_subject) ? {caption: photo.visible_subject} : {}) };
}

async function stagePhotos(page: Record<string, unknown>, plantId: string, resolve: ReferencePhotoResolver) {
  if (!Array.isArray(page.stage_reference_photos) || !Array.isArray(page.growth_stage_ids)) {
    throw new Error("invalid_result");
  }
  const stageIds = new Set(page.growth_stage_ids);
  const photos = await Promise.all(page.stage_reference_photos.slice(0, 24).map(async (value) => {
    const photo = row(value);
    if (typeof photo.stage_id !== "string" || !stageIds.has(photo.stage_id)) return null;
    const resolved = await image(photo, plantId, resolve, "STAGE_REFERENCE");
    return resolved && {stage_id: photo.stage_id, image: resolved};
  }));
  return photos.filter((photo) => photo !== null);
}

/** SELECT adapter returns an array with the single aggregate row above.
 * Counts are text to avoid bigint precision loss; plants is parsed JSONB.
 * The default resolver deliberately supplies placeholders, not guessed URLs.
 */
export function createPlantLibraryReader(
  execute: CatalogueSelect,
  resolvePhoto: ReferencePhotoResolver = async () => null,
  {profiles = false, productionPhotos = false}: {profiles?: boolean; productionPhotos?: boolean} = {},
): PlantLibraryReader {
  return async (request, plantId) => {
    const input = parsePlantLibraryRequest(request);
    try {
      const list = productionPhotos ? catalogueProductionSelect : catalogueSelect;
      const detail = productionPhotos ? catalogueProductionDetailSelect
        : profiles ? catalogueProfileDetailSelect : catalogueDetailSelect;
      const result = await execute(plantId === undefined ? list : detail, Object.freeze([
        input.query, input.category, input.difficulty, input.limit, input.offset,
        ...(plantId === undefined ? [] : [plantId]),
      ]));
      if (!Array.isArray(result) || result.length !== 1) throw new Error("invalid_result");
      const page = row(result[0]);
      if (typeof page.catalogue_available !== "boolean" || !Array.isArray(page.plants) ||
          typeof page.total_matches !== "string" || !/^(0|[1-9][0-9]*)$/.test(page.total_matches) ||
          page.total_matches.length > 16 || BigInt(page.total_matches) > BigInt(Number.MAX_SAFE_INTEGER)) {
        throw new Error("invalid_result");
      }
      const total = Number(page.total_matches);
      if ((!page.catalogue_available && total !== 0) ||
          page.plants.length !== Math.min(input.limit, Math.max(0, total - input.offset))) {
        throw new Error("invalid_result");
      }
      // Validate every row before resolving photos; never leak a bad executor's
      // unpublished/unverified rows or silently drop rows and corrupt counts.
      const publicRows = page.plants.map((value) => {
        const plant = row(value);
        if (plant.is_published !== true || plant.research_status !== "VERIFIED" ||
            (plantId !== undefined && plant.plant_id !== plantId) ||
            !nonblank(plant.plant_id) || !nonblank(plant.common_name) || !nonblank(plant.scientific_name) ||
            typeof plant.category !== "string" || !plantLibraryCategories.includes(plant.category) ||
            (plant.difficulty !== null && (typeof plant.difficulty !== "string" ||
              !plantLibraryDifficulties.includes(plant.difficulty))) ||
            (input.category !== null && plant.category !== input.category) ||
            (input.difficulty !== null && plant.difficulty !== input.difficulty) ||
            ![plant.khmer_name, plant.accepted_name_or_alias].every((v) => v === null || typeof v === "string")) {
          throw new Error("invalid_result");
        }
        return plant;
      });
      for (let i = 1; i < publicRows.length; i++) {
        if ((publicRows[i - 1].plant_id as string) >= (publicRows[i].plant_id as string)) throw new Error("invalid_result");
      }
      const plants = await Promise.all(publicRows.map(async (plant) => ({
        plant_id: plant.plant_id, common_name: plant.common_name, scientific_name: plant.scientific_name,
        accepted_name_or_alias: plant.accepted_name_or_alias, khmer_name: plant.khmer_name,
        category: plant.category, difficulty: plant.difficulty,
        image: await image(plant.reference_photo, plant.plant_id as string, resolvePhoto),
      })));
      return {
        catalogue_available: page.catalogue_available, total_matches: total, plants,
        ...(plantId === undefined ? {} : {
          care_items: page.care_items, growth_stage_ids: page.growth_stage_ids,
          ...(profiles?{profile:catalogueProfile(page.profile)}:{}),
          ...(productionPhotos ? {stage_photos: await stagePhotos(page, plantId, resolvePhoto)} : {}),
        }),
      };
    } catch {
      throw new HttpError(503, "catalogue_unavailable");
    }
  };
}
