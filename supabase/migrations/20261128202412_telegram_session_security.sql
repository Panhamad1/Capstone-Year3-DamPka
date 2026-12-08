-- Applied migration version matches Supabase's UTC migration ledger.
-- Additive security milestone. Catalogue rows, IDs, FKs and client grants stay intact.
BEGIN;

-- Refuse collisions rather than modifying an existing unrelated private schema.
CREATE SCHEMA private;
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA private TO service_role;

CREATE TABLE private.telegram_login_replays (
    launch_hash text PRIMARY KEY CHECK (launch_hash ~ '^[0-9a-f]{64}$'),
    created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    expires_at timestamptz NOT NULL,
    CHECK (expires_at > created_at)
);
CREATE INDEX telegram_login_replays_expiry_idx
    ON private.telegram_login_replays (expires_at);
ALTER TABLE private.telegram_login_replays ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON private.telegram_login_replays FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, DELETE ON private.telegram_login_replays TO service_role;

-- Only the server may invoke this after verifying Telegram's HMAC.
CREATE FUNCTION public.issue_telegram_session(
    p_telegram_user_id bigint,
    p_display_name text,
    p_launch_hash text,
    p_token_hash text,
    p_auth_date bigint
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
    v_user_id uuid;
    v_expires_at timestamptz;
    v_recent_sessions integer;
BEGIN
    IF p_telegram_user_id IS NULL OR p_telegram_user_id <= 0
       OR p_launch_hash IS NULL OR p_launch_hash !~ '^[0-9a-f]{64}$'
       OR p_token_hash IS NULL OR p_token_hash !~ '^[0-9a-f]{64}$'
       OR p_auth_date IS NULL OR p_auth_date <= 0
       OR p_auth_date > extract(epoch FROM clock_timestamp()) + 30
       OR extract(epoch FROM clock_timestamp()) - p_auth_date > 300
    THEN
        RETURN jsonb_build_object('error', 'invalid_telegram_data');
    END IF;

    -- Serializes issuance and revocation for the same verified Telegram identity.
    PERFORM pg_catalog.pg_advisory_xact_lock(p_telegram_user_id);

    -- Bound cleanup work. Expired rows cannot correspond to accepted launch data.
    DELETE FROM private.telegram_login_replays
    WHERE launch_hash IN (
        SELECT r.launch_hash FROM private.telegram_login_replays AS r
        WHERE r.expires_at <= clock_timestamp()
        ORDER BY r.expires_at LIMIT 1000
    );

    IF EXISTS (
        SELECT 1 FROM private.telegram_login_replays AS r
        WHERE r.launch_hash = p_launch_hash
    ) THEN
        RETURN jsonb_build_object('error', 'launch_already_used');
    END IF;

    SELECT u.user_id INTO v_user_id FROM public.app_users AS u
    WHERE u.telegram_user_id = p_telegram_user_id;

    IF v_user_id IS NOT NULL THEN
        SELECT count(*) INTO v_recent_sessions FROM public.app_sessions AS s
        WHERE s.user_id = v_user_id
          AND s.created_at >= clock_timestamp() - interval '10 minutes';
        IF v_recent_sessions >= 10 THEN
            RETURN jsonb_build_object('error', 'session_rate_limited');
        END IF;
    END IF;

    -- ON CONFLICT also rejects concurrent replay with a different claimed ID.
    INSERT INTO private.telegram_login_replays (launch_hash, expires_at)
    VALUES (p_launch_hash, clock_timestamp() + interval '10 minutes')
    ON CONFLICT (launch_hash) DO NOTHING;
    IF NOT FOUND THEN
        RETURN jsonb_build_object('error', 'launch_already_used');
    END IF;

    INSERT INTO public.app_users AS u (telegram_user_id, display_name, last_seen_at)
    VALUES (p_telegram_user_id, nullif(left(btrim(p_display_name), 160), ''), clock_timestamp())
    ON CONFLICT (telegram_user_id) DO UPDATE SET
        display_name = coalesce(EXCLUDED.display_name, u.display_name),
        last_seen_at = EXCLUDED.last_seen_at
    RETURNING u.user_id INTO v_user_id;

    v_expires_at := clock_timestamp() + interval '7 days';
    INSERT INTO public.app_sessions (user_id, token_hash, expires_at)
    VALUES (v_user_id, p_token_hash, v_expires_at);

    RETURN jsonb_build_object('user_id', v_user_id, 'expires_at', v_expires_at);
END;
$$;

REVOKE ALL ON FUNCTION public.issue_telegram_session(bigint, text, text, text, bigint)
    FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.issue_telegram_session(bigint, text, text, text, bigint)
    TO service_role;

-- A private operation and its session/ownership checks run in one transaction.
CREATE FUNCTION public.app_session_action(
    p_token_hash text,
    p_action text,
    p_garden_entry_id uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
    v_user_id uuid;
    v_telegram_user_id bigint;
    v_session public.app_sessions%ROWTYPE;
    v_result jsonb;
BEGIN
    IF p_token_hash IS NULL OR p_token_hash !~ '^[0-9a-f]{64}$' THEN
        RETURN jsonb_build_object('error', 'invalid_session');
    END IF;

    SELECT u.telegram_user_id INTO v_telegram_user_id
    FROM public.app_sessions AS s
    JOIN public.app_users AS u ON u.user_id = s.user_id
    WHERE s.token_hash = p_token_hash;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('error', 'invalid_session');
    END IF;

    -- Same lock order as issuance, including concurrent logout-all requests.
    PERFORM pg_catalog.pg_advisory_xact_lock(v_telegram_user_id);
    SELECT s.* INTO v_session FROM public.app_sessions AS s
    WHERE s.token_hash = p_token_hash FOR UPDATE;

    IF NOT FOUND OR v_session.revoked_at IS NOT NULL
       OR v_session.expires_at <= clock_timestamp() THEN
        RETURN jsonb_build_object('error', 'invalid_session');
    END IF;
    v_user_id := v_session.user_id;

    IF p_action IS NULL OR p_action NOT IN (
        'session.status', 'session.logout', 'session.logout_all', 'gardens.list', 'gardens.get'
    ) THEN
        RETURN jsonb_build_object('error', 'unsupported_action');
    END IF;

    IF p_action = 'session.logout' THEN
        UPDATE public.app_sessions SET revoked_at = clock_timestamp()
        WHERE session_id = v_session.session_id;
        RETURN jsonb_build_object('success', true);
    ELSIF p_action = 'session.logout_all' THEN
        UPDATE public.app_sessions SET revoked_at = clock_timestamp()
        WHERE user_id = v_user_id AND revoked_at IS NULL;
        RETURN jsonb_build_object('success', true);
    ELSIF p_action = 'session.status' THEN
        v_result := jsonb_build_object(
            'user_id', v_user_id, 'expires_at', v_session.expires_at
        );
    ELSIF p_action = 'gardens.list' THEN
        SELECT jsonb_build_object(
            'entries', coalesce(jsonb_agg(to_jsonb(g)), '[]'::jsonb)
        ) INTO v_result FROM (
            SELECT e.garden_entry_id, e.plant_id, e.nickname, e.start_date,
                   e.status, e.notes, e.created_at, e.updated_at
            FROM public.garden_entries AS e WHERE e.user_id = v_user_id
            ORDER BY e.created_at, e.garden_entry_id LIMIT 100
        ) AS g;
    ELSIF p_action = 'gardens.get' THEN
        SELECT jsonb_build_object(
            'entry', jsonb_build_object(
                'garden_entry_id', e.garden_entry_id, 'plant_id', e.plant_id,
                'nickname', e.nickname, 'start_date', e.start_date,
                'status', e.status, 'notes', e.notes,
                'created_at', e.created_at, 'updated_at', e.updated_at
            )
        ) INTO v_result FROM public.garden_entries AS e
        WHERE e.garden_entry_id = p_garden_entry_id AND e.user_id = v_user_id;
        IF NOT FOUND THEN
            RETURN jsonb_build_object('error', 'not_found');
        END IF;
    END IF;

    UPDATE public.app_sessions SET last_seen_at = clock_timestamp()
    WHERE session_id = v_session.session_id;
    RETURN v_result;
END;
$$;

REVOKE ALL ON FUNCTION public.app_session_action(text, text, uuid)
    FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.app_session_action(text, text, uuid)
    TO service_role;

COMMIT;
