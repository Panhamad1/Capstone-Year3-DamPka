ALTER TABLE public.plant_care_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plant_growth_stage_care ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.growth_stages ENABLE ROW LEVEL SECURITY;

GRANT SELECT (template_item_id, plant_id, item_type, sequence, description)
  ON public.plant_care_templates TO dampka_catalogue_reader;
GRANT SELECT (plant_id,stage_id) ON public.plant_growth_stage_care TO dampka_catalogue_reader;
GRANT SELECT (stage_id,stage_name,sort_order) ON public.growth_stages TO dampka_catalogue_reader;
CREATE POLICY production_reviewed_templates ON public.plant_care_templates
  FOR SELECT TO dampka_catalogue_reader USING (
    is_active AND review_status = 'VERIFIED' AND research_status = 'VERIFIED' AND btrim(description) <> '' AND
    EXISTS (SELECT FROM public.plants p WHERE p.plant_id = plant_care_templates.plant_id)
  );
CREATE POLICY production_applicable_stages ON public.plant_growth_stage_care
  FOR SELECT TO dampka_catalogue_reader USING (
    applies AND research_status = 'VERIFIED' AND
    EXISTS (SELECT FROM public.plants p WHERE p.plant_id = plant_growth_stage_care.plant_id)
  );
CREATE POLICY production_stage_labels ON public.growth_stages
  FOR SELECT TO dampka_catalogue_reader USING (
    EXISTS (SELECT FROM public.plant_growth_stage_care g WHERE g.stage_id = growth_stages.stage_id)
  );
ALTER TABLE public.plants ADD CONSTRAINT production_catalogue_excludes_fixtures
  CHECK (plant_id NOT IN ('A','B','C','D'));

-- The production journal is server-only even if another permissive Storage policy exists.
CREATE POLICY production_garden_objects_server_only ON storage.objects AS RESTRICTIVE
  FOR ALL TO anon,authenticated USING (bucket_id <> 'dampka-private-garden')
  WITH CHECK (bucket_id <> 'dampka-private-garden');

GRANT SELECT, INSERT ON public.garden_entries,public.garden_settings,public.garden_tasks TO service_role;
GRANT SELECT (plant_id,is_published,research_status,common_name,scientific_name) ON public.plants TO service_role;
GRANT SELECT (plant_id,stage_id,applies,research_status) ON public.plant_growth_stage_care TO service_role;
GRANT SELECT (template_item_id,plant_id,item_type,sequence,description,care_task,is_active,review_status,research_status)
  ON public.plant_care_templates TO service_role;
