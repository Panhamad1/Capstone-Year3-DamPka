-- Run only after disabling login and draining this role's connections.
-- Remove only the policies, grants and role introduced by catalogue_reader.sql.
BEGIN;

DROP POLICY catalogue_reader_primary_photos_select ON public.plant_photos;
DROP POLICY catalogue_reader_plants_select ON public.plants;

REVOKE SELECT (
    photo_id, plant_id, is_approved_for_publication, research_status, photo_role,
    storage_bucket, storage_path, creator, licence, source_page_url
) ON public.plant_photos FROM dampka_catalogue_reader;
REVOKE SELECT (
    plant_id, common_name, scientific_name, accepted_name_or_alias, khmer_name,
    category, difficulty, is_published, research_status
) ON public.plants FROM dampka_catalogue_reader;
REVOKE USAGE ON SCHEMA public FROM dampka_catalogue_reader;

DROP ROLE dampka_catalogue_reader;

COMMIT;
