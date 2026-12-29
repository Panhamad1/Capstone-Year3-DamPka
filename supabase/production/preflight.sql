-- Validate the existing application schema. Preserve existing rows.
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';

DO $$
BEGIN
  IF to_regprocedure('public.app_session_action(text,text,uuid)') IS NULL OR
     pg_get_function_result(to_regprocedure('public.app_session_action(text,text,uuid)')) <> 'jsonb' OR
     to_regprocedure('public.issue_telegram_session(bigint,text,text,text,bigint)') IS NULL THEN
    RAISE EXCEPTION 'Existing Telegram session migration is required';
  END IF;
  IF EXISTS (SELECT 1 FROM public.plants WHERE plant_id IN ('A','B','C','D')) THEN
    RAISE EXCEPTION 'Synthetic catalogue entries are present. Use the production catalogue baseline';
  END IF;
  IF NOT EXISTS (SELECT FROM pg_class WHERE oid = to_regclass('storage.objects') AND relrowsecurity) THEN
    RAISE EXCEPTION 'Storage object row-level security must be enabled';
  END IF;
  IF EXISTS (
    SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relname IN
      ('app_users','app_sessions','garden_entries','garden_settings','garden_tasks')
      AND (NOT c.relrowsecurity OR has_table_privilege('anon',c.oid,'SELECT,INSERT,UPDATE,DELETE')
        OR has_table_privilege('authenticated',c.oid,'SELECT,INSERT,UPDATE,DELETE')
        OR has_any_column_privilege('anon',c.oid,'SELECT,INSERT,UPDATE')
        OR has_any_column_privilege('authenticated',c.oid,'SELECT,INSERT,UPDATE'))
  ) THEN
    RAISE EXCEPTION 'Private table permissions must be reviewed before migration';
  END IF;
  IF EXISTS (
    SELECT FROM (VALUES
      ('public.app_users','user_id'), ('public.app_sessions','user_id'),
      ('public.garden_entries','user_id'), ('public.garden_entries','garden_entry_id'),
      ('public.garden_settings','garden_entry_id'), ('public.garden_tasks','garden_entry_id'),
      ('public.garden_tasks','garden_task_id')
    ) AS expected(relation, column_name)
    WHERE NOT EXISTS (
      SELECT FROM pg_attribute a WHERE a.attrelid = to_regclass(expected.relation)
        AND a.attname = expected.column_name AND a.atttypid = 'uuid'::regtype AND NOT a.attisdropped
    )
  ) THEN
    RAISE EXCEPTION 'Existing private tables must use the verified UUID ownership schema';
  END IF;
END $$;

-- Resolve expected columns and types without reading existing user records.
SELECT garden_entry_id::uuid,user_id::uuid,plant_id,start_date,nickname,status,notes,created_at,updated_at
FROM public.garden_entries LIMIT 0;
SELECT garden_entry_id::uuid,stage_id,climate_option,growing_place,sunlight_option,pot_size,
       potting_mix,rain_exposure,custom_soil_check_days,updated_at FROM public.garden_settings LIMIT 0;
SELECT garden_task_id::uuid,garden_entry_id::uuid,source_template_item_id,item_type,care_task,
       description,sort_order,interval_days,reminder_enabled,is_done,completed_at,last_done_at,next_due_at,
       updated_at FROM public.garden_tasks LIMIT 0;
SELECT template_item_id,plant_id,item_type,sequence,description,care_task,is_active,review_status,research_status
FROM public.plant_care_templates LIMIT 0;
SELECT plant_id,stage_id,applies,research_status FROM public.plant_growth_stage_care LIMIT 0;
SELECT stage_id,stage_name,sort_order FROM public.growth_stages LIMIT 0;
