-- Staging fixture only. Apply after catalogue_staging_fixture.sql and catalogue_reader.sql.
BEGIN;

-- Fail if the known synthetic baseline is missing. CREATE TABLE also fails on collisions.
DO $$
BEGIN
  IF (SELECT count(*) FROM public.plants) <> 4 OR
     (SELECT count(*) FROM public.plants WHERE common_name = 'Synthetic ' || plant_id
       AND plant_id IN ('A', 'B', 'C', 'D')) <> 4 THEN
    RAISE EXCEPTION 'Expected isolated staging catalogue fixture';
  END IF;
END $$;

-- Shapes and constraints from the saved core and specialized-care DDL.
CREATE TABLE public.plant_care_templates (
    template_item_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    plant_id text NOT NULL REFERENCES public.plants(plant_id) ON UPDATE CASCADE ON DELETE CASCADE,
    item_type text NOT NULL,
    sequence integer NOT NULL CHECK (sequence > 0),
    description text NOT NULL,
    care_task text,
    source_interval_days integer CHECK (source_interval_days IS NULL OR source_interval_days > 0),
    schedule_policy text,
    approved_interval_days integer CHECK (approved_interval_days IS NULL OR approved_interval_days > 0),
    milestone_day_estimate integer CHECK (milestone_day_estimate IS NULL OR milestone_day_estimate > 0),
    source_url text,
    research_notes text,
    source_research_row text,
    review_status text NOT NULL,
    is_active boolean NOT NULL DEFAULT false,
    CONSTRAINT plant_care_templates_type_chk
        CHECK (item_type IN ('Start step', 'Care task', 'Milestone', 'Warning sign'))
);
CREATE INDEX plant_care_templates_plant_idx ON public.plant_care_templates (plant_id);

CREATE TABLE public.growth_stages (
    stage_id text PRIMARY KEY,
    stage_name text NOT NULL,
    sort_order smallint NOT NULL UNIQUE CHECK (sort_order > 0),
    description text
);

CREATE TABLE public.plant_growth_stage_care (
    plant_id text NOT NULL REFERENCES public.plants(plant_id) ON UPDATE CASCADE ON DELETE CASCADE,
    stage_id text NOT NULL REFERENCES public.growth_stages(stage_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    applies boolean NOT NULL,
    draft_stage_check_days integer CHECK (draft_stage_check_days IS NULL OR draft_stage_check_days > 0),
    draft_stage_max_days integer CHECK (draft_stage_max_days IS NULL OR draft_stage_max_days > 0),
    moisture_trigger text,
    water_or_inspection_stage_guidance text,
    fertilizer_stage_guidance text,
    fertilizer_reminder_default text NOT NULL DEFAULT 'OFF — user opt-in only',
    fertilizer_frequency_reference text,
    horticulture_source_url text,
    rule_basis text,
    source_specificity text,
    numerical_interval_status text,
    safety_override text,
    ui_stage_selection_note text,
    PRIMARY KEY (plant_id, stage_id),
    CONSTRAINT stage_max_gte_base_chk CHECK (
        draft_stage_check_days IS NULL OR draft_stage_max_days IS NULL
        OR draft_stage_max_days >= draft_stage_check_days
    ),
    CONSTRAINT stage_fertilizer_reminder_off_chk CHECK (fertilizer_reminder_default ILIKE 'OFF%')
);
CREATE INDEX plant_growth_stage_care_stage_idx ON public.plant_growth_stage_care (stage_id);

ALTER TABLE public.plant_care_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.growth_stages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plant_growth_stage_care ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.plant_care_templates, public.growth_stages,
    public.plant_growth_stage_care FROM PUBLIC, anon, authenticated, dampka_catalogue_reader;
REVOKE ALL ON SEQUENCE public.plant_care_templates_template_item_id_seq
    FROM PUBLIC, anon, authenticated, dampka_catalogue_reader;

GRANT SELECT (template_item_id, plant_id, item_type, sequence, description)
    ON public.plant_care_templates TO dampka_catalogue_reader;
GRANT SELECT (plant_id, stage_id)
    ON public.plant_growth_stage_care TO dampka_catalogue_reader;
GRANT SELECT (stage_id, stage_name, sort_order)
    ON public.growth_stages TO dampka_catalogue_reader;

-- VERIFIED is a synthetic fixture rule pending confirmation of actual template status values.
CREATE POLICY staging_details_care_select ON public.plant_care_templates
    FOR SELECT TO dampka_catalogue_reader USING (
        is_active IS TRUE AND review_status = 'VERIFIED' AND btrim(description) <> ''
        AND EXISTS (SELECT 1 FROM public.plants AS p
            WHERE p.plant_id = plant_care_templates.plant_id
            AND p.is_published IS TRUE AND p.research_status = 'VERIFIED')
    );

-- Applicability is permission to display the stage label, not its draft guidance.
CREATE POLICY staging_details_applicable_stage_select ON public.plant_growth_stage_care
    FOR SELECT TO dampka_catalogue_reader USING (
        applies IS TRUE
        AND EXISTS (SELECT 1 FROM public.plants AS p
            WHERE p.plant_id = plant_growth_stage_care.plant_id
            AND p.is_published IS TRUE AND p.research_status = 'VERIFIED')
    );
CREATE POLICY staging_details_stage_label_select ON public.growth_stages
    FOR SELECT TO dampka_catalogue_reader USING (
        EXISTS (SELECT 1 FROM public.plant_growth_stage_care AS c
            WHERE c.stage_id = growth_stages.stage_id)
    );

COMMIT;
