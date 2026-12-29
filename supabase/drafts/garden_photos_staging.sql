-- Private staging journal. Storage bucket is created separately through its API.
BEGIN;
DO $$ BEGIN
    IF EXISTS(SELECT FROM public.garden_photos) OR
       (SELECT count(*) FROM pg_attribute WHERE attrelid='public.garden_photos'::regclass AND attnum>0 AND NOT attisdropped)<>1
       OR NOT EXISTS(SELECT FROM pg_attribute WHERE attrelid='public.garden_photos'::regclass AND attname='id' AND atttypid='text'::regtype)
       OR (SELECT array_agg(plant_id ORDER BY plant_id) FROM public.plants)<>ARRAY['A','B','C','D'] THEN
        RAISE EXCEPTION 'Expected empty isolated staging photo placeholder';
    END IF;
END $$;
ALTER TABLE public.garden_photos RENAME TO garden_photos_catalogue_fixture;
CREATE TABLE public.garden_photos (
    photo_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    garden_entry_id uuid NOT NULL REFERENCES public.garden_entries ON DELETE CASCADE,
    object_path text NOT NULL UNIQUE,
    status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','ready','deleted')),
    mime_type text NOT NULL CHECK(mime_type IN ('image/jpeg','image/png')),
    byte_size integer NOT NULL CHECK(byte_size BETWEEN 1 AND 5242880),
    sha256 text NOT NULL CHECK(sha256 ~ '^[0-9a-f]{64}$'),
    caption text NOT NULL CHECK(length(caption)<=2000),
    taken_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX garden_photos_entry_idx ON public.garden_photos(garden_entry_id,created_at DESC,photo_id);
CREATE TABLE private.garden_photo_requests (
    user_id uuid NOT NULL REFERENCES public.app_users ON DELETE CASCADE,
    operation_id uuid NOT NULL,
    request_hash bytea NOT NULL,
    photo_id uuid NOT NULL,
    upload_reserved_at timestamptz,
    PRIMARY KEY(user_id,operation_id)
);
CREATE INDEX garden_upload_window_idx ON private.garden_photo_requests(user_id,upload_reserved_at)
    WHERE upload_reserved_at IS NOT NULL;
-- Keep cleanup jobs after entry/account removal and across gateway restarts.
CREATE TABLE private.garden_photo_cleanup (
    object_path text PRIMARY KEY,
    not_before timestamptz NOT NULL DEFAULT clock_timestamp()+interval '2 minutes'
);
ALTER TABLE public.garden_photos ENABLE ROW LEVEL SECURITY;
ALTER TABLE private.garden_photo_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE private.garden_photo_cleanup ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.garden_photos,private.garden_photo_requests,private.garden_photo_cleanup
    FROM PUBLIC,anon,authenticated,dampka_catalogue_reader;
GRANT SELECT,INSERT,UPDATE ON public.garden_photos TO service_role;
GRANT SELECT,INSERT ON private.garden_photo_requests TO service_role;
GRANT SELECT,INSERT,UPDATE,DELETE ON private.garden_photo_cleanup TO service_role;
CREATE TRIGGER garden_photo_revision AFTER INSERT OR UPDATE OR DELETE ON public.garden_photos
    FOR EACH ROW EXECUTE FUNCTION private.advance_garden_care_revision();
CREATE FUNCTION private.queue_deleted_garden_photo() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
BEGIN
    IF TG_OP='DELETE' OR (OLD.status<>'deleted' AND NEW.status='deleted') THEN
        INSERT INTO private.garden_photo_cleanup(object_path) VALUES(OLD.object_path) ON CONFLICT DO NOTHING;
    END IF;
    RETURN NULL;
END $$;
REVOKE ALL ON FUNCTION private.queue_deleted_garden_photo() FROM PUBLIC;
CREATE TRIGGER garden_photo_cleanup AFTER UPDATE OR DELETE ON public.garden_photos
    FOR EACH ROW EXECUTE FUNCTION private.queue_deleted_garden_photo();

CREATE OR REPLACE FUNCTION public.garden_photo_action(p_token_hash text,p_action text,p_garden_entry_id uuid,
    p_photo_id uuid DEFAULT NULL,p_operation_id uuid DEFAULT NULL,p_payload jsonb DEFAULT '{}')
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE v_session jsonb;v_user uuid;v_photo public.garden_photos%ROWTYPE;
    v_receipt private.garden_photo_requests%ROWTYPE;v_hash bytea;v_keys text[];v_taken timestamptz;
    v_id uuid;v_size integer;v_offset integer;v_count integer;v_photos jsonb;
    v_entry_count bigint;v_account_count bigint;v_bytes bigint;
    v_now timestamptz;v_minute bigint;v_day bigint;
BEGIN
    v_session:=public.app_session_action(p_token_hash,'session.status',NULL);
    IF v_session->>'user_id' IS NULL THEN RETURN jsonb_build_object('error','invalid_session'); END IF;
    v_user:=(v_session->>'user_id')::uuid;
    IF NOT EXISTS(SELECT FROM public.garden_entries WHERE garden_entry_id=p_garden_entry_id AND user_id=v_user)
        THEN RETURN jsonb_build_object('error','not_found'); END IF;
    IF p_action IS NULL OR p_action NOT IN ('list','prepare','finish','get','delete')
       OR jsonb_typeof(p_payload) IS DISTINCT FROM 'object' THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
    -- Serialize admissions across devices and entries before checking a receipt.
    -- A pending reservation already consumes its full slot and byte budget.
    IF p_action='prepare' THEN
        PERFORM pg_catalog.pg_advisory_xact_lock(7281,pg_catalog.hashtext(v_user::text));
    END IF;
    IF p_action IN ('list','prepare') THEN
        SELECT count(*) FILTER (WHERE p.garden_entry_id=p_garden_entry_id),
               count(*),coalesce(sum(p.byte_size),0)
          INTO v_entry_count,v_account_count,v_bytes
          FROM public.garden_photos p JOIN public.garden_entries e USING(garden_entry_id)
          WHERE e.user_id=v_user AND p.status IN ('pending','ready');
    END IF;
    IF p_action='list' THEN
        IF p_payload <> '{}' AND ((SELECT count(*) FROM jsonb_object_keys(p_payload))<>1 OR
            jsonb_typeof(p_payload->'offset') IS DISTINCT FROM 'number' OR (p_payload->>'offset') !~ '^[0-9]{1,7}$') THEN
            RETURN jsonb_build_object('error','invalid_request'); END IF;
        v_offset:=coalesce((p_payload->>'offset')::integer,0);
        SELECT count(*) INTO v_count FROM public.garden_photos WHERE garden_entry_id=p_garden_entry_id AND status='ready';
        SELECT coalesce(jsonb_agg(jsonb_build_object('photo_id',photo_id,'caption',caption,'taken_at',taken_at,
            'created_at',created_at,'mime_type',mime_type) ORDER BY created_at DESC,photo_id),'[]') INTO v_photos
          FROM(SELECT * FROM public.garden_photos WHERE garden_entry_id=p_garden_entry_id AND status='ready'
            ORDER BY created_at DESC,photo_id LIMIT 50 OFFSET v_offset) p;
        RETURN jsonb_build_object('photos',v_photos,'next_offset',CASE WHEN v_offset+50<v_count THEN v_offset+50 ELSE NULL END,
            'usage',jsonb_build_object('entry_count',v_entry_count,'account_count',v_account_count,'bytes',v_bytes));
    END IF;
    IF p_action IN ('prepare','delete') THEN
        IF p_operation_id IS NULL THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
        v_hash:=sha256(convert_to(jsonb_build_array(p_action,p_garden_entry_id,p_photo_id,p_payload)::text,'UTF8'));
        SELECT * INTO v_receipt FROM private.garden_photo_requests WHERE user_id=v_user AND operation_id=p_operation_id;
        IF FOUND THEN
            IF v_receipt.request_hash<>v_hash THEN RETURN jsonb_build_object('error','operation_conflict'); END IF;
            SELECT * INTO v_photo FROM public.garden_photos WHERE photo_id=v_receipt.photo_id AND garden_entry_id=p_garden_entry_id;
            IF NOT FOUND OR (p_action='prepare' AND v_photo.status='deleted') THEN RETURN jsonb_build_object('error','not_found'); END IF;
            RETURN to_jsonb(v_photo);
        END IF;
    END IF;
    IF p_action='prepare' THEN
        SELECT array_agg(k ORDER BY k) INTO v_keys FROM jsonb_object_keys(p_payload) k;
        IF v_keys IS DISTINCT FROM ARRAY['caption','mime_type','sha256','size','taken_at']
           OR jsonb_typeof(p_payload->'caption') IS DISTINCT FROM 'string' OR length(p_payload->>'caption')>2000
           OR jsonb_typeof(p_payload->'mime_type') IS DISTINCT FROM 'string' OR p_payload->>'mime_type' NOT IN ('image/jpeg','image/png')
           OR jsonb_typeof(p_payload->'sha256') IS DISTINCT FROM 'string' OR (p_payload->>'sha256') !~ '^[0-9a-f]{64}$'
           OR jsonb_typeof(p_payload->'size') IS DISTINCT FROM 'number' OR (p_payload->>'size') !~ '^[0-9]{1,7}$'
           OR (jsonb_typeof(p_payload->'taken_at') IS DISTINCT FROM 'null' AND jsonb_typeof(p_payload->'taken_at') IS DISTINCT FROM 'string')
            THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
        v_size:=(p_payload->>'size')::integer;
        IF v_size NOT BETWEEN 1 AND 5242880 THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
        IF p_payload->>'taken_at' IS NOT NULL THEN
            IF length(p_payload->>'taken_at')>40 OR (p_payload->>'taken_at') !~ '^\d{4}-\d{2}-\d{2}T.*Z$'
                THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
            BEGIN v_taken:=(p_payload->>'taken_at')::timestamptz;
            EXCEPTION WHEN invalid_datetime_format OR datetime_field_overflow THEN RETURN jsonb_build_object('error','invalid_request'); END;
            IF NOT isfinite(v_taken) OR v_taken>clock_timestamp() OR v_taken<'0001-01-01Z'::timestamptz
                THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
        END IF;
        IF v_entry_count>=10 THEN RETURN jsonb_build_object('error','photo_entry_full'); END IF;
        IF v_account_count>=50 THEN RETURN jsonb_build_object('error','photo_account_full'); END IF;
        IF v_bytes+v_size>26214400 THEN RETURN jsonb_build_object('error','photo_storage_full'); END IF;
        -- Receipts survive entry deletion. Removing a photo cannot reset a rate limit.
        v_now:=clock_timestamp();
        SELECT count(*) FILTER (WHERE upload_reserved_at>v_now-interval '1 minute'),count(*)
          INTO v_minute,v_day FROM private.garden_photo_requests
          WHERE user_id=v_user AND upload_reserved_at>v_now-interval '24 hours';
        IF v_day>=20 THEN RETURN jsonb_build_object('error','photo_day_limit'); END IF;
        IF v_minute>=5 THEN RETURN jsonb_build_object('error','photo_minute_limit'); END IF;
        v_id:=gen_random_uuid();
        INSERT INTO public.garden_photos(photo_id,garden_entry_id,object_path,mime_type,byte_size,sha256,caption,taken_at)
          VALUES(v_id,p_garden_entry_id,v_user::text||'/'||p_garden_entry_id::text||'/'||v_id::text||
            CASE WHEN p_payload->>'mime_type'='image/png' THEN '.png' ELSE '.jpg' END,p_payload->>'mime_type',v_size,
            p_payload->>'sha256',p_payload->>'caption',v_taken) RETURNING * INTO v_photo;
        INSERT INTO private.garden_photo_requests VALUES(v_user,p_operation_id,v_hash,v_id,v_now);
        RETURN to_jsonb(v_photo);
    END IF;
    SELECT * INTO v_photo FROM public.garden_photos WHERE photo_id=p_photo_id AND garden_entry_id=p_garden_entry_id FOR UPDATE;
    IF NOT FOUND OR v_photo.status='deleted' THEN RETURN jsonb_build_object('error','not_found'); END IF;
    IF p_payload<>'{}' THEN RETURN jsonb_build_object('error','invalid_request'); END IF;
    IF p_action='finish' THEN
        UPDATE public.garden_photos SET status='ready' WHERE photo_id=p_photo_id AND status='pending' RETURNING * INTO v_photo;
        IF NOT FOUND THEN SELECT * INTO v_photo FROM public.garden_photos WHERE photo_id=p_photo_id; END IF;
    ELSIF p_action='delete' THEN
        UPDATE public.garden_photos SET status='deleted',caption='',taken_at=NULL WHERE photo_id=p_photo_id RETURNING * INTO v_photo;
        INSERT INTO private.garden_photo_requests VALUES(v_user,p_operation_id,v_hash,p_photo_id,NULL);
    ELSIF v_photo.status<>'ready' THEN RETURN jsonb_build_object('error','not_found'); END IF;
    RETURN to_jsonb(v_photo);
END $$;

CREATE FUNCTION public.abandon_garden_photo(p_photo_id uuid,p_object_path text)
RETURNS void LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE v_photo public.garden_photos%ROWTYPE;
BEGIN
    IF p_object_path !~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/[0-9a-f-]{36}\.(png|jpg)$'
       OR split_part(split_part(p_object_path,'/',3),'.',1)<>p_photo_id::text THEN RAISE EXCEPTION 'Invalid cleanup target'; END IF;
    SELECT * INTO v_photo FROM public.garden_photos WHERE photo_id=p_photo_id FOR UPDATE;
    IF FOUND AND (v_photo.status='ready' OR v_photo.object_path<>p_object_path) THEN RETURN; END IF;
    IF FOUND THEN UPDATE public.garden_photos SET status='deleted',caption='',taken_at=NULL WHERE photo_id=p_photo_id AND status='pending'; END IF;
    INSERT INTO private.garden_photo_cleanup(object_path) VALUES(p_object_path) ON CONFLICT DO NOTHING;
END $$;
CREATE OR REPLACE FUNCTION public.garden_photo_cleanup_jobs() RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE v_jobs jsonb;
BEGIN
    UPDATE public.garden_photos SET status='deleted',caption='',taken_at=NULL
        WHERE status='pending' AND created_at<clock_timestamp()-interval '1 day';
    SELECT coalesce(jsonb_agg(object_path),'[]') INTO v_jobs FROM(SELECT q.object_path FROM private.garden_photo_cleanup q
      WHERE q.not_before<=clock_timestamp() AND NOT EXISTS (
          SELECT FROM public.garden_photos p WHERE p.object_path=q.object_path AND p.status<>'deleted'
      ) ORDER BY q.not_before,q.object_path LIMIT 20) j;
    RETURN v_jobs;
END
$$;
CREATE FUNCTION public.complete_garden_photo_cleanup(p_object_path text) RETURNS void
LANGUAGE sql SECURITY INVOKER SET search_path='' AS $$
    DELETE FROM private.garden_photo_cleanup WHERE object_path=p_object_path AND not_before<=clock_timestamp()
$$;
REVOKE ALL ON FUNCTION public.garden_photo_action(text,text,uuid,uuid,uuid,jsonb),public.abandon_garden_photo(uuid,text),
    public.garden_photo_cleanup_jobs(),public.complete_garden_photo_cleanup(text) FROM PUBLIC,anon,authenticated,dampka_catalogue_reader;
GRANT EXECUTE ON FUNCTION public.garden_photo_action(text,text,uuid,uuid,uuid,jsonb),public.abandon_garden_photo(uuid,text),
    public.garden_photo_cleanup_jobs(),public.complete_garden_photo_cleanup(text) TO service_role;
COMMIT;
