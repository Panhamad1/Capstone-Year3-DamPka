-- Staging-only upgrade: atomic add/remove of this entry's personal plan items.
BEGIN;
GRANT DELETE ON public.garden_tasks TO service_role;

CREATE OR REPLACE FUNCTION public.edit_garden_plan(
    p_token_hash text, p_operation_id uuid, p_garden_entry_id uuid,
    p_expected_tasks jsonb, p_tasks jsonb
) RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE
    v_session jsonb;
    v_user_id uuid;
    v_hash bytea;
    v_receipt private.garden_plan_requests%ROWTYPE;
    v_expected jsonb;
    v_next jsonb;
    v_current jsonb;
BEGIN
    -- Serializes edits and revocation for this verified identity in one transaction.
    v_session := public.app_session_action(p_token_hash, 'session.status', NULL);
    IF v_session->>'user_id' IS NULL THEN
        RETURN jsonb_build_object('error', 'invalid_session');
    END IF;
    v_user_id := (v_session->>'user_id')::uuid;
    IF NOT EXISTS (SELECT FROM public.garden_entries e
        WHERE e.garden_entry_id = p_garden_entry_id AND e.user_id = v_user_id) THEN
        RETURN jsonb_build_object('error', 'not_found');
    END IF;
    IF p_operation_id IS NULL OR jsonb_typeof(p_expected_tasks) IS DISTINCT FROM 'array'
       OR jsonb_typeof(p_tasks) IS DISTINCT FROM 'array' THEN
        RETURN jsonb_build_object('error', 'invalid_request');
    END IF;
    IF jsonb_array_length(p_tasks) > 1000 OR jsonb_array_length(p_expected_tasks) > 1000 THEN
        RETURN jsonb_build_object('error', 'invalid_request');
    END IF;
    IF EXISTS (SELECT FROM jsonb_array_elements(p_tasks || p_expected_tasks) t
        WHERE jsonb_typeof(t) IS DISTINCT FROM 'object') THEN
        RETURN jsonb_build_object('error', 'invalid_request');
    END IF;
    IF EXISTS (SELECT FROM jsonb_array_elements(p_tasks || p_expected_tasks) t
        WHERE (SELECT count(*) FROM jsonb_object_keys(t)) <> 2
          OR jsonb_typeof(t->'garden_task_id') IS DISTINCT FROM 'string'
          OR (t->>'garden_task_id') !~ '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
          OR jsonb_typeof(t->'description') IS DISTINCT FROM 'string'
          OR length(btrim(t->>'description')) = 0 OR length(t->>'description') > 2000) THEN
        RETURN jsonb_build_object('error', 'invalid_request');
    END IF;
    IF (SELECT count(DISTINCT t->>'garden_task_id') FROM jsonb_array_elements(p_tasks) t)
          <> jsonb_array_length(p_tasks)
       OR (SELECT count(DISTINCT t->>'garden_task_id') FROM jsonb_array_elements(p_expected_tasks) t)
          <> jsonb_array_length(p_expected_tasks) THEN
        RETURN jsonb_build_object('error', 'invalid_request');
    END IF;
    SELECT coalesce(jsonb_agg(t ORDER BY t->>'garden_task_id'), '[]') INTO v_expected
        FROM jsonb_array_elements(p_expected_tasks) t;
    SELECT coalesce(jsonb_agg(t ORDER BY t->>'garden_task_id'), '[]') INTO v_next
        FROM jsonb_array_elements(p_tasks) t;
    v_hash := sha256(convert_to(jsonb_build_array(p_garden_entry_id, v_expected, v_next)::text, 'UTF8'));
    SELECT * INTO v_receipt FROM private.garden_plan_requests
        WHERE user_id = v_user_id AND operation_id = p_operation_id;
    IF FOUND THEN
        IF v_receipt.request_hash <> v_hash THEN
            RETURN jsonb_build_object('error', 'operation_conflict');
        END IF;
        RETURN jsonb_build_object('garden_entry_id', v_receipt.garden_entry_id, 'success', true);
    END IF;
    PERFORM 1 FROM public.garden_tasks WHERE garden_entry_id = p_garden_entry_id
        ORDER BY garden_task_id FOR UPDATE;
    SELECT coalesce(jsonb_agg(jsonb_build_object('garden_task_id', garden_task_id,
        'description', description) ORDER BY garden_task_id), '[]') INTO v_current
        FROM public.garden_tasks WHERE garden_entry_id = p_garden_entry_id;
    IF v_current IS DISTINCT FROM v_expected THEN
        RETURN jsonb_build_object('error', 'plan_conflict');
    END IF;
    -- A client may introduce only personal care tasks, never catalogue links.
    IF EXISTS (SELECT FROM jsonb_array_elements(v_next) n
        JOIN public.garden_tasks t ON t.garden_task_id = (n->>'garden_task_id')::uuid
        WHERE t.garden_entry_id <> p_garden_entry_id) THEN
        RETURN jsonb_build_object('error', 'plan_conflict');
    END IF;
    DELETE FROM public.garden_tasks t WHERE t.garden_entry_id = p_garden_entry_id
        AND NOT EXISTS (SELECT FROM jsonb_array_elements(v_next) n
            WHERE (n->>'garden_task_id')::uuid = t.garden_task_id);
    INSERT INTO public.garden_tasks (garden_task_id, garden_entry_id, item_type, care_task,
        description, sort_order)
        SELECT n.garden_task_id, p_garden_entry_id, 'Care task', 'Other', n.description,
            coalesce((SELECT max(sort_order) FROM public.garden_tasks WHERE garden_entry_id=p_garden_entry_id),0)
                + row_number() OVER (ORDER BY n.garden_task_id)::integer
        FROM jsonb_to_recordset(v_next) AS n(garden_task_id uuid, description text)
        WHERE NOT EXISTS (SELECT FROM public.garden_tasks t WHERE t.garden_task_id=n.garden_task_id);
    UPDATE public.garden_tasks t SET description = n.description, updated_at = clock_timestamp()
        FROM jsonb_to_recordset(v_next) AS n(garden_task_id uuid, description text)
        WHERE t.garden_entry_id = p_garden_entry_id AND t.garden_task_id = n.garden_task_id
          AND t.description IS DISTINCT FROM n.description;
    INSERT INTO private.garden_plan_requests VALUES (v_user_id, p_operation_id, p_garden_entry_id, v_hash);
    RETURN jsonb_build_object('garden_entry_id', p_garden_entry_id, 'success', true);
END $$;
REVOKE ALL ON FUNCTION public.edit_garden_plan(text,uuid,uuid,jsonb,jsonb)
    FROM PUBLIC, anon, authenticated, dampka_catalogue_reader;
GRANT EXECUTE ON FUNCTION public.edit_garden_plan(text,uuid,uuid,jsonb,jsonb) TO service_role;
COMMIT;
