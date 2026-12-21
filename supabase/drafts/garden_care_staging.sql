-- Staging only. Run after garden_plan_membership_staging.sql.
BEGIN;
ALTER TABLE public.garden_entries ADD COLUMN care_revision integer NOT NULL DEFAULT 0;
ALTER TABLE public.garden_tasks ADD COLUMN record_kind text NOT NULL DEFAULT 'custom'
    CHECK (record_kind IN ('check','fertilizer','custom'));

CREATE TABLE public.garden_care_records (
    record_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    garden_entry_id uuid NOT NULL REFERENCES public.garden_entries ON DELETE CASCADE,
    garden_task_id uuid REFERENCES public.garden_tasks ON DELETE SET NULL,
    task_description text,
    kind text NOT NULL CHECK (kind IN ('observation','watered','fertilized','taskDone')),
    moisture text CHECK (moisture IN ('dry','moist','wet')),
    occurred_at timestamptz NOT NULL,
    note text NOT NULL DEFAULT '' CHECK (length(note) <= 2000),
    CHECK ((kind = 'observation') = (moisture IS NOT NULL))
);
CREATE INDEX garden_care_records_entry_idx ON public.garden_care_records(garden_entry_id, occurred_at DESC, record_id);
CREATE TABLE private.garden_care_requests (
    user_id uuid NOT NULL REFERENCES public.app_users ON DELETE CASCADE,
    operation_id uuid NOT NULL,
    garden_entry_id uuid NOT NULL REFERENCES public.garden_entries ON DELETE CASCADE,
    request_hash bytea NOT NULL,
    PRIMARY KEY(user_id, operation_id)
);
ALTER TABLE public.garden_care_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE private.garden_care_requests ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.garden_care_records, private.garden_care_requests FROM PUBLIC, anon, authenticated, dampka_catalogue_reader;
GRANT SELECT, INSERT ON public.garden_care_records, private.garden_care_requests TO service_role;
GRANT UPDATE (garden_task_id) ON public.garden_care_records TO service_role;
GRANT UPDATE (notes, status, updated_at, care_revision) ON public.garden_entries TO service_role;
GRANT UPDATE (record_kind, interval_days, reminder_enabled, is_done, completed_at, last_done_at, next_due_at)
    ON public.garden_tasks TO service_role;

-- A plan membership/text edit also invalidates an open workspace editor.
CREATE FUNCTION private.advance_garden_care_revision() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
BEGIN
    UPDATE public.garden_entries SET care_revision = care_revision + 1, updated_at = clock_timestamp()
        WHERE garden_entry_id = CASE WHEN TG_OP = 'DELETE' THEN OLD.garden_entry_id ELSE NEW.garden_entry_id END;
    RETURN NULL;
END $$;
REVOKE ALL ON FUNCTION private.advance_garden_care_revision() FROM PUBLIC;
CREATE TRIGGER garden_task_revision AFTER INSERT OR UPDATE OR DELETE ON public.garden_tasks
    FOR EACH ROW EXECUTE FUNCTION private.advance_garden_care_revision();

CREATE FUNCTION public.read_garden_workspace(p_token_hash text, p_garden_entry_id uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE v_session jsonb; v_entry public.garden_entries%ROWTYPE; v_tasks jsonb; v_records jsonb;
BEGIN
    v_session := public.app_session_action(p_token_hash, 'session.status', NULL);
    IF v_session->>'user_id' IS NULL THEN RETURN jsonb_build_object('error','invalid_session'); END IF;
    SELECT * INTO v_entry FROM public.garden_entries WHERE garden_entry_id = p_garden_entry_id
        AND user_id = (v_session->>'user_id')::uuid;
    IF NOT FOUND THEN RETURN jsonb_build_object('error','not_found'); END IF;
    IF (SELECT count(*) FROM public.garden_tasks WHERE garden_entry_id = p_garden_entry_id) > 1000 THEN
        RETURN jsonb_build_object('error','operation_failed');
    END IF;
    SELECT coalesce(jsonb_agg(jsonb_build_object('garden_task_id',garden_task_id,
        'item_type',item_type,'description',description,'reminder_enabled',reminder_enabled,
        'is_done',is_done,'record_kind',record_kind,'interval_days',interval_days,
        'last_done_at',last_done_at) ORDER BY sort_order,garden_task_id),'[]') INTO v_tasks
        FROM public.garden_tasks WHERE garden_entry_id = p_garden_entry_id;
    -- Recent history is explicitly bounded; older records remain in the database.
    SELECT coalesce(jsonb_agg(to_jsonb(r) ORDER BY occurred_at DESC,record_id),'[]') INTO v_records
        FROM (SELECT record_id, garden_task_id, task_description, kind, moisture, occurred_at, note
          FROM public.garden_care_records WHERE garden_entry_id = p_garden_entry_id
          ORDER BY occurred_at DESC,record_id LIMIT 100) r;
    RETURN jsonb_build_object('entry',jsonb_build_object('garden_entry_id',v_entry.garden_entry_id,
        'plant_id',v_entry.plant_id,'nickname',v_entry.nickname,'start_date',v_entry.start_date,
        'status',v_entry.status),'revision',v_entry.care_revision,'notes',coalesce(v_entry.notes,''),
        'tasks',v_tasks,'records',v_records);
END $$;

CREATE FUNCTION public.mutate_garden_care(p_token_hash text, p_operation_id uuid,
    p_garden_entry_id uuid, p_expected_revision integer, p_kind text, p_payload jsonb)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE
    v_session jsonb; v_user uuid; v_entry public.garden_entries%ROWTYPE;
    v_task public.garden_tasks%ROWTYPE; v_receipt private.garden_care_requests%ROWTYPE;
    v_hash bytea; v_keys text[]; v_task_id uuid; v_interval integer; v_time timestamptz;
BEGIN
    v_session := public.app_session_action(p_token_hash, 'session.status', NULL);
    IF v_session->>'user_id' IS NULL THEN RETURN jsonb_build_object('error','invalid_session'); END IF;
    v_user := (v_session->>'user_id')::uuid;
    SELECT * INTO v_entry FROM public.garden_entries WHERE garden_entry_id=p_garden_entry_id
        AND user_id=v_user FOR UPDATE;
    IF NOT FOUND THEN RETURN jsonb_build_object('error','not_found'); END IF;
    IF p_operation_id IS NULL OR p_expected_revision IS NULL OR p_expected_revision < 0
       OR jsonb_typeof(p_payload) IS DISTINCT FROM 'object' THEN
        RETURN jsonb_build_object('error','invalid_request');
    END IF;
    v_hash := sha256(convert_to(jsonb_build_array(p_garden_entry_id,p_expected_revision,p_kind,p_payload)::text,'UTF8'));
    SELECT * INTO v_receipt FROM private.garden_care_requests WHERE user_id=v_user AND operation_id=p_operation_id;
    IF FOUND THEN
        IF v_receipt.request_hash <> v_hash THEN RETURN jsonb_build_object('error','operation_conflict'); END IF;
        RETURN jsonb_build_object('success',true,'garden_entry_id',p_garden_entry_id);
    END IF;
    IF v_entry.care_revision <> p_expected_revision THEN RETURN jsonb_build_object('error','plan_conflict'); END IF;
    SELECT array_agg(k ORDER BY k) INTO v_keys FROM jsonb_object_keys(p_payload) k;
    IF p_kind = 'note' THEN
        IF v_keys IS DISTINCT FROM ARRAY['text'] OR jsonb_typeof(p_payload->'text') IS DISTINCT FROM 'string'
           OR length(p_payload->>'text') > 4000 THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
        UPDATE public.garden_entries SET notes=p_payload->>'text' WHERE garden_entry_id=p_garden_entry_id;
    ELSIF p_kind = 'status' THEN
        IF v_keys IS DISTINCT FROM ARRAY['active'] OR jsonb_typeof(p_payload->'active') IS DISTINCT FROM 'boolean'
            THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
        UPDATE public.garden_entries SET status=CASE WHEN (p_payload->>'active')::boolean THEN 'active' ELSE 'stopped' END
            WHERE garden_entry_id=p_garden_entry_id;
    ELSIF p_kind IN ('task.schedule','task.complete','record') THEN
        IF p_payload->>'task_id' IS NOT NULL THEN
            IF jsonb_typeof(p_payload->'task_id') <> 'string' OR (p_payload->>'task_id') !~ '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
                THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
            v_task_id := (p_payload->>'task_id')::uuid;
            SELECT * INTO v_task FROM public.garden_tasks WHERE garden_task_id=v_task_id AND garden_entry_id=p_garden_entry_id FOR UPDATE;
            IF NOT FOUND THEN RETURN jsonb_build_object('error','not_found'); END IF;
        END IF;
        IF p_kind = 'task.schedule' THEN
            IF v_keys IS DISTINCT FROM ARRAY['enabled','interval_days','record_kind','task_id'] OR v_task_id IS NULL
               OR v_task.item_type <> 'Care task' OR jsonb_typeof(p_payload->'enabled') IS DISTINCT FROM 'boolean'
               OR p_payload->>'record_kind' IS NULL OR p_payload->>'record_kind' NOT IN ('check','fertilizer','custom')
               OR jsonb_typeof(p_payload->'record_kind') IS DISTINCT FROM 'string'
               OR (jsonb_typeof(p_payload->'interval_days') IS DISTINCT FROM 'null' AND
                   (jsonb_typeof(p_payload->'interval_days') IS DISTINCT FROM 'number' OR
                    (p_payload->>'interval_days') !~ '^[0-9]{1,4}$')) THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
            v_interval := (p_payload->>'interval_days')::integer;
            IF v_interval NOT BETWEEN 1 AND 3650 OR ((p_payload->>'enabled')::boolean AND v_interval IS NULL)
               THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
            -- Changing the record category starts a fresh schedule; old logs keep their meaning.
            UPDATE public.garden_tasks SET interval_days=v_interval, reminder_enabled=(p_payload->>'enabled')::boolean,
                last_done_at=CASE WHEN record_kind=p_payload->>'record_kind' THEN last_done_at ELSE NULL END,
                record_kind=p_payload->>'record_kind', next_due_at=NULL, updated_at=clock_timestamp()
                WHERE garden_task_id=v_task_id;
        ELSIF p_kind = 'task.complete' THEN
            IF v_keys IS DISTINCT FROM ARRAY['done','task_id'] OR v_task_id IS NULL
               OR v_task.item_type NOT IN ('Start step','Milestone') OR jsonb_typeof(p_payload->'done') IS DISTINCT FROM 'boolean'
                THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
            UPDATE public.garden_tasks SET is_done=(p_payload->>'done')::boolean,
                completed_at=CASE WHEN (p_payload->>'done')::boolean THEN clock_timestamp() ELSE NULL END,
                updated_at=clock_timestamp() WHERE garden_task_id=v_task_id;
        ELSE
            IF v_keys IS DISTINCT FROM ARRAY['kind','moisture','note','occurred_at','task_id']
               OR jsonb_typeof(p_payload->'kind') IS DISTINCT FROM 'string'
               OR p_payload->>'kind' NOT IN ('observation','watered','fertilized','taskDone')
               OR jsonb_typeof(p_payload->'note') IS DISTINCT FROM 'string' OR length(p_payload->>'note') > 2000
               OR jsonb_typeof(p_payload->'occurred_at') IS DISTINCT FROM 'string'
               OR length(p_payload->>'occurred_at') > 40
               OR (p_payload->>'occurred_at') !~ '^\d{4}-\d{2}-\d{2}T.*Z$'
               OR (jsonb_typeof(p_payload->'task_id') IS DISTINCT FROM 'string' AND jsonb_typeof(p_payload->'task_id') IS DISTINCT FROM 'null')
               OR (CASE WHEN p_payload->>'kind'='observation' THEN
                    p_payload->>'moisture' IS NULL OR p_payload->>'moisture' NOT IN ('dry','moist','wet')
                  ELSE jsonb_typeof(p_payload->'moisture') IS DISTINCT FROM 'null' END)
                THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
            BEGIN v_time := (p_payload->>'occurred_at')::timestamptz;
            EXCEPTION WHEN invalid_datetime_format OR datetime_field_overflow THEN RETURN jsonb_build_object('error','invalid_request'); END;
            IF NOT isfinite(v_time) OR v_time > clock_timestamp()
               OR v_time < v_entry.start_date::timestamp AT TIME ZONE 'Asia/Phnom_Penh'
               OR v_entry.status <> 'active' THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
            IF (p_payload->>'kind'='taskDone' AND v_task_id IS NULL)
               OR (v_task_id IS NOT NULL AND (v_task.item_type <> 'Care task' OR
                 p_payload->>'kind' <> CASE v_task.record_kind WHEN 'check' THEN 'observation'
                   WHEN 'fertilizer' THEN 'fertilized' ELSE 'taskDone' END)) THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
            INSERT INTO public.garden_care_records(garden_entry_id,garden_task_id,task_description,kind,moisture,occurred_at,note)
                VALUES (p_garden_entry_id,v_task_id,v_task.description,p_payload->>'kind',p_payload->>'moisture',v_time,p_payload->>'note');
            IF v_task_id IS NOT NULL THEN
                UPDATE public.garden_tasks SET last_done_at=greatest(last_done_at,v_time),updated_at=clock_timestamp()
                    WHERE garden_task_id=v_task_id;
            END IF;
        END IF;
    ELSE RETURN jsonb_build_object('error','invalid_request');
    END IF;
    UPDATE public.garden_entries SET care_revision=care_revision+1,updated_at=clock_timestamp() WHERE garden_entry_id=p_garden_entry_id;
    INSERT INTO private.garden_care_requests VALUES(v_user,p_operation_id,p_garden_entry_id,v_hash);
    RETURN jsonb_build_object('success',true,'garden_entry_id',p_garden_entry_id);
END $$;
CREATE FUNCTION public.read_garden_reminders(p_token_hash text)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE v_session jsonb; v_user uuid; v_items jsonb;
BEGIN
    v_session := public.app_session_action(p_token_hash, 'session.status', NULL);
    IF v_session->>'user_id' IS NULL THEN RETURN jsonb_build_object('error','invalid_session'); END IF;
    v_user := (v_session->>'user_id')::uuid;
    IF (SELECT count(*) FROM public.garden_tasks t JOIN public.garden_entries e USING(garden_entry_id)
        WHERE e.user_id=v_user AND e.status='active' AND t.reminder_enabled) > 1000 THEN
        RETURN jsonb_build_object('error','operation_failed');
    END IF;
    SELECT coalesce(jsonb_agg(jsonb_build_object('entry',jsonb_build_object(
        'garden_entry_id',e.garden_entry_id,'plant_id',e.plant_id,'nickname',e.nickname,
        'start_date',e.start_date,'status',e.status),'task',jsonb_build_object(
        'garden_task_id',t.garden_task_id,'item_type',t.item_type,'description',t.description,
        'reminder_enabled',t.reminder_enabled,'is_done',t.is_done,'record_kind',t.record_kind,
        'interval_days',t.interval_days,'last_done_at',t.last_done_at)) ORDER BY e.created_at,t.sort_order,t.garden_task_id),'[]')
        INTO v_items FROM public.garden_entries e JOIN public.garden_tasks t USING(garden_entry_id)
        WHERE e.user_id=v_user AND e.status='active' AND t.reminder_enabled;
    RETURN jsonb_build_object('reminders',v_items);
END $$;
REVOKE ALL ON FUNCTION public.read_garden_reminders(text), public.read_garden_workspace(text,uuid),
    public.mutate_garden_care(text,uuid,uuid,integer,text,jsonb) FROM PUBLIC, anon, authenticated, dampka_catalogue_reader;
GRANT EXECUTE ON FUNCTION public.read_garden_reminders(text), public.read_garden_workspace(text,uuid),
    public.mutate_garden_care(text,uuid,uuid,integer,text,jsonb) TO service_role;
COMMIT;
