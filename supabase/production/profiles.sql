CREATE TABLE public.plant_catalogue_profiles (
  plant_id text PRIMARY KEY REFERENCES public.plants ON DELETE CASCADE,
  source_review_status text NOT NULL CHECK (source_review_status = 'VERIFIED'),
  profile_content jsonb NOT NULL CHECK (jsonb_typeof(profile_content) = 'object')
);
ALTER TABLE public.plant_catalogue_profiles ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.plant_catalogue_profiles FROM PUBLIC,anon,authenticated;
GRANT SELECT (plant_id,profile_content) ON public.plant_catalogue_profiles TO dampka_catalogue_reader;
CREATE POLICY production_reviewed_profiles ON public.plant_catalogue_profiles
  FOR SELECT TO dampka_catalogue_reader USING (
    source_review_status = 'VERIFIED' AND EXISTS (
      SELECT FROM public.plants p WHERE p.plant_id = plant_catalogue_profiles.plant_id
    )
  );
