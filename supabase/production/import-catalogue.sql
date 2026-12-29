-- Build this template with tool/prepare-production-catalogue.mjs.
-- Run only as a separately approved rollout after applying the candidate migration.
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';

DO $dampka_import$
DECLARE
  source text := /* APPROVED_PAYLOAD */;
  bundle jsonb;
  rows_changed integer;
BEGIN
  IF current_setting('dampka.approved_catalogue_sha256', true) IS DISTINCT FROM
     encode(sha256(convert_to(source, 'UTF8')), 'hex') THEN
    RAISE EXCEPTION 'Explicit production approval for this workbook payload is required';
  END IF;
  PERFORM set_config('dampka.approved_catalogue_sha256', '', true);
  bundle := source::jsonb;
  LOCK TABLE public.plants, public.plant_catalogue_profiles, public.plant_care_templates,
    public.plant_growth_stage_care IN SHARE ROW EXCLUSIVE MODE;

  IF (SELECT count(*) FROM public.plants) <> 30 OR
     EXISTS (SELECT FROM public.plants WHERE plant_id !~ '^PLANT-(00[1-9]|0[12][0-9]|030)$' OR is_published) OR
     EXISTS (SELECT FROM public.plant_catalogue_profiles) OR
     (SELECT count(*) FROM public.plant_care_templates) <> 347 OR
     (SELECT count(*) FROM public.plant_growth_stage_care) <> 120 OR
     jsonb_array_length(bundle->'profiles') <> 30 OR jsonb_array_length(bundle->'care') <> 347 OR
     jsonb_array_length(bundle->'stages') <> 120 THEN
    RAISE EXCEPTION 'Production catalogue baseline differs from the first-import review';
  END IF;

  WITH source_rows AS (
    SELECT * FROM jsonb_to_recordset(bundle->'profiles') AS p(plant_id text, common_name text,
      scientific_name text, accepted_name_or_alias text, khmer_name text, category text, difficulty text)
  )
  UPDATE public.plants AS target SET
    common_name = p.common_name, scientific_name = p.scientific_name,
    accepted_name_or_alias = nullif(p.accepted_name_or_alias,''), khmer_name = nullif(p.khmer_name,''),
    category = p.category, difficulty = p.difficulty, research_status = 'VERIFIED',
    is_published = true, updated_at = clock_timestamp()
  FROM source_rows p WHERE target.plant_id = p.plant_id;
  GET DIAGNOSTICS rows_changed = ROW_COUNT;
  IF rows_changed <> 30 THEN RAISE EXCEPTION 'Workbook plant IDs do not match the baseline'; END IF;

  INSERT INTO public.plant_catalogue_profiles(plant_id,source_review_status,profile_content)
  SELECT plant_id,'VERIFIED',profile_content
  FROM jsonb_to_recordset(bundle->'profiles') p(plant_id text,profile_content jsonb);

  UPDATE public.plant_care_templates AS target SET
    description = t.description, care_task = nullif(t.care_task,''), schedule_policy = t.schedule_policy,
    source_url = t.source_url, source_research_row = t.source_research_row,
    research_notes = coalesce(t.research_notes,'') || E'\nWorkbook status: ' || t.review_status,
    research_status = 'VERIFIED', review_status = 'VERIFIED', is_active = true
  FROM jsonb_to_recordset(bundle->'care') t(plant_id text,item_type text,sequence integer,description text,
    care_task text,schedule_policy text,source_url text,source_research_row text,research_notes text,review_status text)
  WHERE (target.plant_id,target.item_type,target.sequence) = (t.plant_id,t.item_type,t.sequence);
  GET DIAGNOSTICS rows_changed = ROW_COUNT;
  IF rows_changed <> 347 OR EXISTS (
    SELECT FROM public.plant_care_templates GROUP BY plant_id,item_type,sequence HAVING count(*) > 1
  ) THEN RAISE EXCEPTION 'Workbook care keys do not match the baseline'; END IF;

  UPDATE public.plant_growth_stage_care AS target SET research_status = 'VERIFIED'
  FROM jsonb_to_recordset(bundle->'stages') s(plant_id text,stage_id text,applies boolean)
  WHERE (target.plant_id,target.stage_id,target.applies) = (s.plant_id,s.stage_id,s.applies);
  GET DIAGNOSTICS rows_changed = ROW_COUNT;
  IF rows_changed <> 120 THEN RAISE EXCEPTION 'Workbook stage applicability differs from the baseline'; END IF;
END $dampka_import$;
COMMIT;
