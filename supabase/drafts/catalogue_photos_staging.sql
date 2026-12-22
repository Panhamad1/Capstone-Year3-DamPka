-- Isolated workbook staging schema only. The fixture table predates gallery metadata.
BEGIN;
DO $$
BEGIN
  IF (SELECT count(*) FROM public.plants
      WHERE plant_id IN ('A', 'B', 'C', 'D') AND common_name = 'Synthetic ' || plant_id) <> 4 THEN
    RAISE EXCEPTION 'Expected the staging catalogue';
  END IF;
END $$;

ALTER TABLE public.plant_photos
  ADD COLUMN IF NOT EXISTS stage_id text,
  ADD COLUMN IF NOT EXISTS visible_subject text;
GRANT SELECT (stage_id, visible_subject) ON public.plant_photos TO dampka_catalogue_reader;

DROP POLICY IF EXISTS production_catalogue_stage_reference_photos ON public.plant_photos;
CREATE POLICY production_catalogue_stage_reference_photos ON public.plant_photos
  FOR SELECT TO dampka_catalogue_reader USING (
    is_approved_for_publication AND research_status = 'VERIFIED'
    AND photo_role = 'STAGE_REFERENCE' AND storage_bucket = 'dampka-catalogue-images'
    AND EXISTS (
      SELECT FROM public.plant_growth_stage_care g
      WHERE g.plant_id = plant_photos.plant_id AND g.stage_id = plant_photos.stage_id
    )
  );
COMMIT;
