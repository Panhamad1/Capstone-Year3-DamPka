-- Synthetic fixtures for a fresh staging database and the local SQL test.
BEGIN;

CREATE TABLE public.plants (
  plant_id text PRIMARY KEY, common_name text, scientific_name text,
  accepted_name_or_alias text, khmer_name text, category text, difficulty text,
  is_published boolean, research_status text, review_notes text
);
CREATE TABLE public.plant_photos (
  photo_id bigint PRIMARY KEY, plant_id text REFERENCES public.plants,
  is_approved_for_publication boolean, research_status text, photo_role text,
  storage_bucket text, storage_path text, creator text, licence text,
  source_page_url text, review_notes text
);
CREATE TABLE public.app_sessions (id text);
CREATE TABLE public.garden_entries (id text);
CREATE TABLE public.garden_photos (id text);
CREATE FUNCTION public.app_session_action(text, text, uuid) RETURNS integer
  LANGUAGE sql SECURITY DEFINER AS 'SELECT 1';
REVOKE EXECUTE ON FUNCTION public.app_session_action(text, text, uuid) FROM PUBLIC;
INSERT INTO public.plants VALUES
  ('A', 'Synthetic A', 'Test A', NULL, NULL, 'Other', 'Easy', true, 'VERIFIED', 'Internal'),
  ('B', 'Synthetic B', 'Test B', NULL, NULL, 'Other', 'Easy', false, 'VERIFIED', 'Internal'),
  ('C', 'Synthetic C', 'Test C', NULL, NULL, 'Other', 'Easy', true, 'PENDING_REVIEW', 'Internal'),
  ('D', 'Synthetic D', 'Test D', NULL, NULL, 'Other', 'Easy', true, 'VERIFIED', 'Internal');
INSERT INTO public.plant_photos
SELECT id, plant, approved, status, role, 'catalogue', 'test.png', credit,
       'Synthetic licence', 'https://example.invalid/photo', 'Internal'
FROM (VALUES
  (1, 'A', true, 'VERIFIED', 'PRIMARY', 'Synthetic credit'),
  (2, 'A', false, 'VERIFIED', 'PRIMARY', 'Synthetic credit'),
  (3, 'A', true, 'PENDING_REVIEW', 'PRIMARY', 'Synthetic credit'),
  (4, 'A', true, 'VERIFIED', 'STAGE_REFERENCE', 'Synthetic credit'),
  (5, 'A', true, 'VERIFIED', 'PRIMARY', ' '),
  (6, 'B', true, 'VERIFIED', 'PRIMARY', 'Synthetic credit'),
  (7, 'C', true, 'VERIFIED', 'PRIMARY', 'Synthetic credit'),
  (8, 'D', true, 'VERIFIED', 'PRIMARY', NULL)
) AS examples(id, plant, approved, status, role, credit);

ALTER TABLE public.plants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plant_photos ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.plants, public.plant_photos, public.app_sessions,
    public.garden_entries, public.garden_photos FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.app_session_action(text, text, uuid)
    FROM anon, authenticated;

COMMIT;
