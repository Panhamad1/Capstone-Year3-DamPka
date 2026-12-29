-- Draft for review. Keep outside migrations until approved for rollout.
BEGIN;

-- Enable login separately only after the grants and policies have been verified.
CREATE ROLE dampka_catalogue_reader WITH
    NOLOGIN NOINHERIT NOSUPERUSER NOCREATEROLE NOCREATEDB NOREPLICATION NOBYPASSRLS;

ALTER TABLE public.plants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plant_photos ENABLE ROW LEVEL SECURITY;

GRANT USAGE ON SCHEMA public TO dampka_catalogue_reader;

GRANT SELECT (
    plant_id, common_name, scientific_name, accepted_name_or_alias, khmer_name,
    category, difficulty, is_published, research_status
) ON public.plants TO dampka_catalogue_reader;

GRANT SELECT (
    photo_id, plant_id, is_approved_for_publication, research_status, photo_role,
    storage_bucket, storage_path, creator, licence, source_page_url
) ON public.plant_photos TO dampka_catalogue_reader;

CREATE POLICY catalogue_reader_plants_select ON public.plants
    FOR SELECT TO dampka_catalogue_reader
    USING (is_published IS TRUE AND research_status = 'VERIFIED');

CREATE POLICY catalogue_reader_primary_photos_select ON public.plant_photos
    FOR SELECT TO dampka_catalogue_reader
    USING (
        is_approved_for_publication IS TRUE
        AND research_status = 'VERIFIED'
        AND photo_role = 'PRIMARY'
        AND nullif(btrim(storage_bucket), '') IS NOT NULL
        AND nullif(btrim(storage_path), '') IS NOT NULL
        AND nullif(btrim(creator), '') IS NOT NULL
        AND nullif(btrim(licence), '') IS NOT NULL
        AND nullif(btrim(source_page_url), '') IS NOT NULL
        AND EXISTS (
            SELECT 1 FROM public.plants AS p
            WHERE p.plant_id = plant_photos.plant_id
              AND p.is_published IS TRUE
              AND p.research_status = 'VERIFIED'
        )
    );

COMMIT;
