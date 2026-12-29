-- Draft. Only for the isolated staging catalogue fixture. Review before applying.
BEGIN;

DO $$
BEGIN
    IF (SELECT array_agg(plant_id ORDER BY plant_id) FROM public.plants) <> ARRAY['A','B','C','D']
       OR (SELECT count(*) FROM public.plants WHERE common_name = 'Synthetic ' || plant_id) <> 4
       OR EXISTS (SELECT 1 FROM public.app_sessions)
       OR EXISTS (SELECT 1 FROM public.garden_entries)
       OR EXISTS (
           SELECT 1 FROM pg_attribute
           WHERE attrelid IN ('public.app_sessions'::regclass, 'public.garden_entries'::regclass)
             AND attnum > 0 AND NOT attisdropped
             AND (attname <> 'id' OR atttypid <> 'text'::regtype)
       )
       OR NOT EXISTS (
           SELECT 1 FROM pg_proc
           WHERE oid = to_regprocedure('public.app_session_action(text,text,uuid)')
             AND prorettype = 'integer'::regtype AND btrim(prosrc) = 'SELECT 1'
       ) THEN
        RAISE EXCEPTION 'Expected isolated staging plants and empty session/garden stubs';
    END IF;
END $$;

-- Retain the empty placeholders for rollback without altering their contents.
ALTER TABLE public.app_sessions RENAME TO app_sessions_catalogue_fixture;
ALTER TABLE public.garden_entries RENAME TO garden_entries_catalogue_fixture;
ALTER FUNCTION public.app_session_action(text, text, uuid) RENAME TO app_session_action_catalogue_fixture;

-- The owner and garden fields follow the saved garden DDL. The session fields
-- implement the contract consumed by the existing Telegram session migration.
CREATE TABLE public.app_users (
    user_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    telegram_user_id bigint NOT NULL UNIQUE CHECK (telegram_user_id > 0),
    display_name text,
    created_at timestamptz NOT NULL DEFAULT now(),
    last_seen_at timestamptz
);

CREATE TABLE public.app_sessions (
    session_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL REFERENCES public.app_users(user_id) ON DELETE CASCADE,
    token_hash text NOT NULL UNIQUE CHECK (token_hash ~ '^[0-9a-f]{64}$'),
    created_at timestamptz NOT NULL DEFAULT now(),
    expires_at timestamptz NOT NULL CHECK (expires_at > created_at),
    revoked_at timestamptz,
    last_seen_at timestamptz
);
CREATE INDEX app_sessions_user_idx ON public.app_sessions (user_id);

CREATE TABLE public.garden_entries (
    garden_entry_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL REFERENCES public.app_users(user_id) ON UPDATE CASCADE ON DELETE CASCADE,
    plant_id text NOT NULL REFERENCES public.plants(plant_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    nickname text,
    start_date date NOT NULL,
    status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'stopped')),
    notes text,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX garden_entries_user_idx ON public.garden_entries (user_id);
CREATE INDEX garden_entries_plant_idx ON public.garden_entries (plant_id);

CREATE TABLE public.garden_settings (
    garden_entry_id uuid PRIMARY KEY REFERENCES public.garden_entries(garden_entry_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    stage_id text REFERENCES public.growth_stages(stage_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    climate_option text,
    growing_place text CHECK (growing_place IN ('Indoor', 'Balcony', 'Outdoor')),
    sunlight_option text,
    pot_size text,
    potting_mix text,
    rain_exposure text,
    custom_soil_check_days integer CHECK (custom_soil_check_days > 0),
    calculation_version text,
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.garden_tasks (
    garden_task_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    garden_entry_id uuid NOT NULL REFERENCES public.garden_entries(garden_entry_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    source_template_item_id bigint REFERENCES public.plant_care_templates(template_item_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    item_type text NOT NULL CHECK (item_type IN ('Start step', 'Care task', 'Milestone', 'Warning sign')),
    care_task text,
    description text NOT NULL,
    sort_order integer NOT NULL DEFAULT 1 CHECK (sort_order > 0),
    interval_days integer CHECK (interval_days > 0),
    reminder_enabled boolean NOT NULL DEFAULT false,
    is_done boolean NOT NULL DEFAULT false,
    completed_at timestamptz,
    last_done_at timestamptz,
    next_due_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT garden_tasks_enabled_requires_interval_chk
        CHECK (NOT reminder_enabled OR (item_type = 'Care task' AND interval_days IS NOT NULL)),
    CONSTRAINT garden_tasks_entry_task_unique UNIQUE (garden_entry_id, garden_task_id)
);
CREATE INDEX garden_tasks_entry_idx ON public.garden_tasks (garden_entry_id);
CREATE INDEX garden_tasks_source_template_idx ON public.garden_tasks (source_template_item_id);

ALTER TABLE public.app_users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.garden_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.garden_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.garden_tasks ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.app_users, public.app_sessions, public.garden_entries,
    public.garden_settings, public.garden_tasks FROM PUBLIC, anon, authenticated, dampka_catalogue_reader;
GRANT SELECT, INSERT, UPDATE ON public.app_users, public.app_sessions TO service_role;
GRANT SELECT, INSERT ON public.garden_entries, public.garden_settings, public.garden_tasks TO service_role;
GRANT SELECT (plant_id, is_published, research_status) ON public.plants TO service_role;
GRANT SELECT (plant_id, stage_id, applies) ON public.plant_growth_stage_care TO service_role;
GRANT SELECT (template_item_id, plant_id, item_type, sequence, description, care_task, is_active, review_status)
    ON public.plant_care_templates TO service_role;

COMMIT;
