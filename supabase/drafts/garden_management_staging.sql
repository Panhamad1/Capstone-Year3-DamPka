-- Staging only. Entry settings and removal; preserve creation receipts so a
-- delayed create retry cannot resurrect a deliberately deleted garden entry.
BEGIN;
ALTER TABLE private.garden_create_requests DROP CONSTRAINT garden_create_requests_garden_entry_id_fkey;
CREATE TABLE private.garden_management_requests (
    user_id uuid NOT NULL REFERENCES public.app_users ON DELETE CASCADE,
    operation_id uuid NOT NULL,
    garden_entry_id uuid NOT NULL,
    request_hash bytea NOT NULL,
    PRIMARY KEY(user_id,operation_id)
);
ALTER TABLE private.garden_management_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.garden_management_requests FROM PUBLIC,anon,authenticated,dampka_catalogue_reader;
GRANT SELECT,INSERT ON private.garden_management_requests TO service_role;
GRANT UPDATE(nickname,start_date) ON public.garden_entries TO service_role;
GRANT UPDATE(stage_id,climate_option,growing_place,sunlight_option,pot_size,potting_mix,rain_exposure,updated_at)
    ON public.garden_settings TO service_role;
GRANT DELETE ON public.garden_entries TO service_role;

CREATE FUNCTION public.read_garden_overview(p_token_hash text,p_garden_entry_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE v_base jsonb; v_settings jsonb;
BEGIN
    v_base := public.read_garden_workspace(p_token_hash,p_garden_entry_id);
    IF v_base->>'error' IS NOT NULL THEN RETURN v_base; END IF;
    SELECT jsonb_build_object('stage_id',stage_id,'climate_option',climate_option,
        'growing_place',growing_place,'sunlight_option',sunlight_option,'pot_size',pot_size,
        'potting_mix',potting_mix,'rain_exposure',rain_exposure) INTO v_settings
        FROM public.garden_settings WHERE garden_entry_id=p_garden_entry_id;
    RETURN v_base || jsonb_build_object('settings',v_settings,'applicable_stages',
        (SELECT coalesce(jsonb_agg(s.stage_id ORDER BY s.stage_id),'[]') FROM public.plant_growth_stage_care s
          JOIN public.garden_entries e ON e.plant_id=s.plant_id WHERE e.garden_entry_id=p_garden_entry_id AND s.applies));
END $$;

CREATE FUNCTION public.manage_garden_entry(p_token_hash text,p_operation_id uuid,p_garden_entry_id uuid,
    p_expected_revision integer,p_kind text,p_payload jsonb)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE v_session jsonb;v_user uuid;v_entry public.garden_entries%ROWTYPE;
    v_receipt private.garden_management_requests%ROWTYPE;v_hash bytea;v_keys text[];v_date date;v_conditions jsonb;
BEGIN
    v_session := public.app_session_action(p_token_hash,'session.status',NULL);
    IF v_session->>'user_id' IS NULL THEN RETURN jsonb_build_object('error','invalid_session'); END IF;
    v_user := (v_session->>'user_id')::uuid;
    IF p_operation_id IS NULL OR p_expected_revision IS NULL OR p_expected_revision<0
       OR jsonb_typeof(p_payload) IS DISTINCT FROM 'object' OR p_kind IS NULL
       OR p_kind NOT IN ('settings','delete') THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
    v_hash := sha256(convert_to(jsonb_build_array(p_garden_entry_id,p_expected_revision,p_kind,p_payload)::text,'UTF8'));
    SELECT * INTO v_receipt FROM private.garden_management_requests WHERE user_id=v_user AND operation_id=p_operation_id;
    IF FOUND THEN
        IF v_receipt.request_hash<>v_hash THEN RETURN jsonb_build_object('error','operation_conflict'); END IF;
        RETURN jsonb_build_object('success',true,'garden_entry_id',v_receipt.garden_entry_id);
    END IF;
    SELECT * INTO v_entry FROM public.garden_entries WHERE garden_entry_id=p_garden_entry_id AND user_id=v_user FOR UPDATE;
    IF NOT FOUND THEN RETURN jsonb_build_object('error','not_found'); END IF;
    IF v_entry.care_revision<>p_expected_revision THEN RETURN jsonb_build_object('error','plan_conflict'); END IF;
    SELECT array_agg(k ORDER BY k) INTO v_keys FROM jsonb_object_keys(p_payload) k;
    IF p_kind='delete' THEN
        IF p_payload<>'{}'::jsonb THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
        DELETE FROM public.garden_entries WHERE garden_entry_id=p_garden_entry_id;
    ELSE
        IF v_keys IS DISTINCT FROM ARRAY['conditions','nickname','stage_id','start_date']
           OR jsonb_typeof(p_payload->'nickname') IS DISTINCT FROM 'string' OR length(p_payload->>'nickname')>100
           OR jsonb_typeof(p_payload->'start_date') IS DISTINCT FROM 'string'
           OR (p_payload->>'start_date') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
           OR (p_payload->>'start_date') LIKE '0000-%'
           OR (jsonb_typeof(p_payload->'stage_id') IS DISTINCT FROM 'null' AND jsonb_typeof(p_payload->'stage_id') IS DISTINCT FROM 'string')
           OR jsonb_typeof(p_payload->'conditions') IS DISTINCT FROM 'object' THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
        BEGIN v_date := (p_payload->>'start_date')::date;
        EXCEPTION WHEN invalid_datetime_format OR datetime_field_overflow THEN RETURN jsonb_build_object('error','invalid_request'); END;
        IF EXISTS(SELECT FROM public.garden_care_records WHERE garden_entry_id=p_garden_entry_id
            AND (occurred_at AT TIME ZONE 'Asia/Phnom_Penh')::date<v_date) THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
        IF p_payload->>'stage_id' IS NOT NULL AND NOT EXISTS(SELECT FROM public.plant_growth_stage_care
            WHERE plant_id=v_entry.plant_id AND stage_id=p_payload->>'stage_id' AND applies) THEN RETURN jsonb_build_object('error','invalid_stage'); END IF;
        v_conditions := p_payload->'conditions';
        IF EXISTS(SELECT FROM jsonb_each(v_conditions) c(k,v)
          WHERE k NOT IN ('climate_option','growing_place','sunlight_option','pot_size','potting_mix','rain_exposure')
            OR jsonb_typeof(v) IS DISTINCT FROM 'string' OR length(v #>> '{}')>200)
          OR v_conditions->>'growing_place' NOT IN ('Indoor','Balcony','Outdoor') THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
        UPDATE public.garden_entries SET nickname=nullif(btrim(p_payload->>'nickname'),''),start_date=v_date,
            care_revision=care_revision+1,updated_at=clock_timestamp() WHERE garden_entry_id=p_garden_entry_id;
        UPDATE public.garden_settings SET stage_id=p_payload->>'stage_id',climate_option=v_conditions->>'climate_option',
            growing_place=v_conditions->>'growing_place',sunlight_option=v_conditions->>'sunlight_option',pot_size=v_conditions->>'pot_size',
            potting_mix=v_conditions->>'potting_mix',rain_exposure=v_conditions->>'rain_exposure',updated_at=clock_timestamp()
            WHERE garden_entry_id=p_garden_entry_id;
    END IF;
    INSERT INTO private.garden_management_requests VALUES(v_user,p_operation_id,p_garden_entry_id,v_hash);
    RETURN jsonb_build_object('success',true,'garden_entry_id',p_garden_entry_id);
END $$;
REVOKE ALL ON FUNCTION public.read_garden_overview(text,uuid),public.manage_garden_entry(text,uuid,uuid,integer,text,jsonb)
    FROM PUBLIC,anon,authenticated,dampka_catalogue_reader;
GRANT EXECUTE ON FUNCTION public.read_garden_overview(text,uuid),public.manage_garden_entry(text,uuid,uuid,integer,text,jsonb) TO service_role;
COMMIT;
