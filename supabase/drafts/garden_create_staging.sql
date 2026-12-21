-- Draft. Run after the staging garden schema and existing Telegram session migration.
BEGIN;

CREATE TABLE private.garden_create_requests (
    user_id uuid NOT NULL REFERENCES public.app_users(user_id) ON DELETE CASCADE,
    operation_id uuid NOT NULL,
    request_hash bytea NOT NULL,
    garden_entry_id uuid NOT NULL REFERENCES public.garden_entries(garden_entry_id) ON DELETE CASCADE,
    PRIMARY KEY (user_id, operation_id)
);
ALTER TABLE private.garden_create_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.garden_create_requests FROM PUBLIC, anon, authenticated, dampka_catalogue_reader;
GRANT SELECT, INSERT ON private.garden_create_requests TO service_role;

CREATE FUNCTION public.create_garden_entry(
    p_token_hash text,
    p_operation_id uuid,
    p_plant_id text,
    p_start_date date,
    p_nickname text DEFAULT NULL,
    p_stage_id text DEFAULT NULL,
    p_check_days integer DEFAULT NULL,
    p_conditions jsonb DEFAULT '{}'::jsonb
)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE
    v_session jsonb;
    v_user_id uuid;
    v_nickname text := nullif(btrim(p_nickname), '');
    v_request_hash bytea;
    v_receipt private.garden_create_requests%ROWTYPE;
    v_entry_id uuid;
    v_plant_visible boolean;
BEGIN
    -- Reuse the session check and per-Telegram-user transaction lock used by logout.
    v_session := public.app_session_action(p_token_hash, 'session.status', NULL);
    IF v_session->>'user_id' IS NULL THEN
        RETURN jsonb_build_object('error', 'invalid_session');
    END IF;
    v_user_id := (v_session->>'user_id')::uuid;

    IF p_operation_id IS NULL OR p_plant_id IS NULL OR p_plant_id !~ '^[A-Za-z0-9][A-Za-z0-9_-]{0,79}$'
       OR p_start_date IS NULL OR NOT isfinite(p_start_date) OR length(v_nickname) > 100
       OR p_check_days <= 0 OR jsonb_typeof(p_conditions) IS DISTINCT FROM 'object' THEN
        RETURN jsonb_build_object('error', 'invalid_request');
    END IF;
    IF EXISTS (
        SELECT 1 FROM jsonb_each(p_conditions) AS c(key, value)
        WHERE key NOT IN ('climate_option','growing_place','sunlight_option','pot_size','potting_mix','rain_exposure')
           OR jsonb_typeof(value) <> 'string' OR length(value #>> '{}') > 200
    ) OR p_conditions->>'growing_place' NOT IN ('Indoor', 'Balcony', 'Outdoor') THEN
        RETURN jsonb_build_object('error', 'invalid_request');
    END IF;

    v_request_hash := sha256(convert_to(jsonb_build_array(p_plant_id, p_start_date, v_nickname,
        p_stage_id, p_check_days, p_conditions)::text, 'UTF8'));
    SELECT r.* INTO v_receipt FROM private.garden_create_requests AS r
    WHERE r.user_id = v_user_id AND r.operation_id = p_operation_id;
    IF FOUND THEN
        IF v_receipt.request_hash <> v_request_hash THEN
            RETURN jsonb_build_object('error', 'operation_conflict');
        END IF;
        RETURN jsonb_build_object('garden_entry_id', v_receipt.garden_entry_id);
    END IF;

    -- Check catalogue eligibility and copy from one database snapshot.
    WITH published AS (
        SELECT p.plant_id FROM public.plants AS p WHERE p.plant_id = p_plant_id
          AND p.is_published IS TRUE AND p.research_status = 'VERIFIED'
    ), entry AS (
        INSERT INTO public.garden_entries (user_id, plant_id, nickname, start_date)
        SELECT v_user_id, p.plant_id, v_nickname, p_start_date FROM published AS p
        WHERE p_stage_id IS NULL OR EXISTS (
            SELECT 1 FROM public.plant_growth_stage_care AS s WHERE s.plant_id = p.plant_id
              AND s.stage_id = p_stage_id AND s.applies IS TRUE
        ) RETURNING garden_entry_id, plant_id
    ), settings AS (
        INSERT INTO public.garden_settings (garden_entry_id, stage_id, custom_soil_check_days,
            climate_option, growing_place, sunlight_option, pot_size, potting_mix, rain_exposure)
        SELECT e.garden_entry_id, p_stage_id, p_check_days, p_conditions->>'climate_option',
            p_conditions->>'growing_place', p_conditions->>'sunlight_option', p_conditions->>'pot_size',
            p_conditions->>'potting_mix', p_conditions->>'rain_exposure' FROM entry AS e
    ), tasks AS (
        -- VERIFIED is the staging fixture rule. Keep reminders and schedule fields at their defaults.
        INSERT INTO public.garden_tasks (garden_entry_id, source_template_item_id, item_type,
            care_task, description, sort_order)
        SELECT e.garden_entry_id, t.template_item_id, t.item_type, t.care_task, t.description,
            row_number() OVER (ORDER BY t.sequence, t.template_item_id)::integer
        FROM entry AS e JOIN public.plant_care_templates AS t USING (plant_id)
        WHERE t.is_active IS TRUE AND t.review_status = 'VERIFIED' AND btrim(t.description) <> ''
    ) SELECT EXISTS (SELECT 1 FROM published), (SELECT garden_entry_id FROM entry)
        INTO v_plant_visible, v_entry_id;

    IF v_entry_id IS NULL THEN
        RETURN jsonb_build_object('error', CASE WHEN v_plant_visible THEN 'invalid_stage' ELSE 'plant_not_found' END);
    END IF;

    INSERT INTO private.garden_create_requests (user_id, operation_id, request_hash, garden_entry_id)
    VALUES (v_user_id, p_operation_id, v_request_hash, v_entry_id);
    RETURN jsonb_build_object('garden_entry_id', v_entry_id);
END;
$$;

REVOKE ALL ON FUNCTION public.create_garden_entry(text, uuid, text, date, text, text, integer, jsonb)
    FROM PUBLIC, anon, authenticated, dampka_catalogue_reader;
GRANT EXECUTE ON FUNCTION public.create_garden_entry(text, uuid, text, date, text, text, integer, jsonb)
    TO service_role;

COMMIT;
