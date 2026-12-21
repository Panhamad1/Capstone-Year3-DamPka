-- Only for the isolated staging catalogue. User approved APPROVED workbook rows
-- as reviewed prototype data for staging on 16 December 2026. No photo approval.
BEGIN;
CREATE TABLE public.plant_catalogue_profiles(
    plant_id text PRIMARY KEY REFERENCES public.plants ON DELETE CASCADE,
    source_review_status text NOT NULL CHECK(source_review_status LIKE 'APPROVED%'),
    profile_content jsonb NOT NULL CHECK(jsonb_typeof(profile_content)='object')
);
ALTER TABLE public.plant_catalogue_profiles ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.plant_catalogue_profiles FROM PUBLIC,anon,authenticated,dampka_catalogue_reader;
GRANT SELECT(plant_id,profile_content,source_review_status) ON public.plant_catalogue_profiles TO dampka_catalogue_reader;
CREATE POLICY staging_reviewed_profile ON public.plant_catalogue_profiles FOR SELECT TO dampka_catalogue_reader USING(
    source_review_status LIKE 'APPROVED%' AND EXISTS(SELECT FROM public.plants p
      WHERE p.plant_id=plant_catalogue_profiles.plant_id AND p.is_published AND p.research_status='VERIFIED')
);
CREATE TABLE private.catalogue_workbook_imports(
    source_hash text PRIMARY KEY CHECK(source_hash ~ '^[0-9a-f]{64}$'),
    source_url text NOT NULL,
    imported_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    source_rows jsonb NOT NULL
);
ALTER TABLE private.catalogue_workbook_imports ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.catalogue_workbook_imports FROM PUBLIC,anon,authenticated,dampka_catalogue_reader,service_role;
COMMIT;
