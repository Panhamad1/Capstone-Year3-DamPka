-- Staging only. Independent personal checklist/milestone additions and history pages.
BEGIN;
CREATE FUNCTION public.create_garden_item(p_token_hash text,p_operation_id uuid,p_garden_entry_id uuid,
    p_expected_revision integer,p_kind text,p_payload jsonb)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE v_session jsonb;v_user uuid;v_entry public.garden_entries%ROWTYPE;v_hash bytea;
    v_receipt private.garden_management_requests%ROWTYPE;v_keys text[];
BEGIN
    v_session:=public.app_session_action(p_token_hash,'session.status',NULL);
    IF v_session->>'user_id' IS NULL THEN RETURN jsonb_build_object('error','invalid_session'); END IF;
    v_user:=(v_session->>'user_id')::uuid;
    SELECT * INTO v_entry FROM public.garden_entries WHERE garden_entry_id=p_garden_entry_id AND user_id=v_user FOR UPDATE;
    IF NOT FOUND THEN RETURN jsonb_build_object('error','not_found'); END IF;
    IF p_kind IS DISTINCT FROM 'item.create' OR p_operation_id IS NULL OR p_expected_revision IS NULL OR p_expected_revision<0
       OR jsonb_typeof(p_payload) IS DISTINCT FROM 'object' THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
    SELECT array_agg(k ORDER BY k) INTO v_keys FROM jsonb_object_keys(p_payload) k;
    IF v_keys IS DISTINCT FROM ARRAY['description','item_type'] OR jsonb_typeof(p_payload->'item_type') IS DISTINCT FROM 'string'
       OR p_payload->>'item_type' NOT IN ('Start step','Care task','Milestone','Warning sign')
       OR jsonb_typeof(p_payload->'description') IS DISTINCT FROM 'string' OR length(btrim(p_payload->>'description'))=0
       OR length(p_payload->>'description')>2000 THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
    v_hash:=sha256(convert_to(jsonb_build_array(p_garden_entry_id,p_expected_revision,p_kind,p_payload)::text,'UTF8'));
    SELECT * INTO v_receipt FROM private.garden_management_requests WHERE user_id=v_user AND operation_id=p_operation_id;
    IF FOUND THEN
        IF v_receipt.request_hash<>v_hash THEN RETURN jsonb_build_object('error','operation_conflict'); END IF;
        RETURN jsonb_build_object('success',true,'garden_entry_id',p_garden_entry_id);
    END IF;
    IF v_entry.care_revision<>p_expected_revision THEN RETURN jsonb_build_object('error','plan_conflict'); END IF;
    IF (SELECT count(*) FROM public.garden_tasks WHERE garden_entry_id=p_garden_entry_id)>=1000
        THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
    INSERT INTO public.garden_tasks(garden_entry_id,item_type,care_task,description,sort_order)
      SELECT p_garden_entry_id,p_payload->>'item_type',CASE WHEN p_payload->>'item_type'='Care task' THEN 'Other' ELSE NULL END,
        p_payload->>'description',coalesce(max(sort_order),0)+1 FROM public.garden_tasks WHERE garden_entry_id=p_garden_entry_id;
    INSERT INTO private.garden_management_requests VALUES(v_user,p_operation_id,p_garden_entry_id,v_hash);
    RETURN jsonb_build_object('success',true,'garden_entry_id',p_garden_entry_id);
END $$;
CREATE FUNCTION public.read_garden_history(p_token_hash text,p_garden_entry_id uuid,p_offset integer DEFAULT 0)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE v_session jsonb;v_records jsonb;v_total bigint;
BEGIN
    v_session:=public.app_session_action(p_token_hash,'session.status',NULL);
    IF v_session->>'user_id' IS NULL THEN RETURN jsonb_build_object('error','invalid_session'); END IF;
    IF NOT EXISTS(SELECT FROM public.garden_entries WHERE garden_entry_id=p_garden_entry_id AND user_id=(v_session->>'user_id')::uuid)
        THEN RETURN jsonb_build_object('error','not_found'); END IF;
    IF p_offset IS NULL OR p_offset<0 OR p_offset>9999999 THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
    SELECT count(*) INTO v_total FROM public.garden_care_records WHERE garden_entry_id=p_garden_entry_id;
    SELECT coalesce(jsonb_agg(to_jsonb(r) ORDER BY occurred_at DESC,record_id),'[]') INTO v_records
      FROM(SELECT record_id,garden_task_id,task_description,kind,moisture,occurred_at,note FROM public.garden_care_records
        WHERE garden_entry_id=p_garden_entry_id ORDER BY occurred_at DESC,record_id LIMIT 20 OFFSET p_offset) r;
    RETURN jsonb_build_object('records',v_records,'next_offset',CASE WHEN p_offset+20<v_total THEN p_offset+20 ELSE NULL END);
END $$;
REVOKE ALL ON FUNCTION public.create_garden_item(text,uuid,uuid,integer,text,jsonb),public.read_garden_history(text,uuid,integer)
    FROM PUBLIC,anon,authenticated,dampka_catalogue_reader;
GRANT EXECUTE ON FUNCTION public.create_garden_item(text,uuid,uuid,integer,text,jsonb),public.read_garden_history(text,uuid,integer) TO service_role;
COMMIT;
