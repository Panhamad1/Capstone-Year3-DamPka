GRANT SELECT (stage_id, visible_subject)
  ON public.plant_photos TO dampka_catalogue_reader;

DROP POLICY IF EXISTS production_catalogue_stage_reference_photos ON public.plant_photos;
CREATE POLICY production_catalogue_stage_reference_photos ON public.plant_photos
  FOR SELECT TO dampka_catalogue_reader USING (
    is_approved_for_publication
    AND research_status = 'VERIFIED'
    AND photo_role = 'STAGE_REFERENCE'
    AND storage_bucket = 'dampka-catalogue-images'
    AND EXISTS (
      SELECT FROM public.plant_growth_stage_care g
      WHERE g.plant_id = plant_photos.plant_id AND g.stage_id = plant_photos.stage_id
    )
  );
