-- Integration checks use transaction-local synthetic rows and always roll back.
BEGIN;
SET LOCAL ROLE service_role;

DO $$
DECLARE
    v_a uuid;
    v_b uuid;
    v_plant text;
    v_garden_a uuid;
    v_garden_b uuid;
    v_result jsonb;
    v_second_hash text := repeat('c', 64);
    v_now bigint := floor(extract(epoch FROM clock_timestamp()))::bigint;
    i integer;
BEGIN
    IF EXISTS (SELECT 1 FROM public.app_users WHERE telegram_user_id IN (9007199254740001, 9007199254740002)) THEN
        RAISE EXCEPTION 'Synthetic test IDs already exist. Refuse to touch them.';
    END IF;

    v_result := public.issue_telegram_session(9007199254740001, 'Synthetic A', repeat('1',64), repeat('a',64), v_now);
    v_a := (v_result->>'user_id')::uuid;
    IF v_a IS NULL THEN RAISE EXCEPTION 'Session issuance failed'; END IF;

    v_result := public.issue_telegram_session(9007199254740001, 'Synthetic A', repeat('1',64), repeat('b',64), v_now);
    IF v_result->>'error' IS DISTINCT FROM 'launch_already_used' THEN RAISE EXCEPTION 'Replay was accepted'; END IF;
    IF (SELECT count(*) FROM public.app_sessions WHERE user_id=v_a) <> 1 THEN RAISE EXCEPTION 'Replay added session'; END IF;

    v_result := public.issue_telegram_session(9007199254740002, 'Synthetic B', repeat('2',64), repeat('b',64), v_now);
    v_b := (v_result->>'user_id')::uuid;
    IF v_b IS NULL OR v_a = v_b THEN RAISE EXCEPTION 'Users not independent'; END IF;

    SELECT plant_id INTO STRICT v_plant FROM public.plants ORDER BY plant_id LIMIT 1;
    INSERT INTO public.garden_entries(user_id,plant_id,start_date,status,nickname)
    VALUES(v_a,v_plant,current_date,'active','Synthetic A') RETURNING garden_entry_id INTO v_garden_a;
    INSERT INTO public.garden_entries(user_id,plant_id,start_date,status,nickname)
    VALUES(v_b,v_plant,current_date,'active','Synthetic B') RETURNING garden_entry_id INTO v_garden_b;

    v_result := public.app_session_action(repeat('a',64),'gardens.list',NULL);
    IF jsonb_array_length(v_result->'entries') <> 1 OR
       v_result->'entries'->0->>'garden_entry_id' <> v_garden_a::text THEN
        RAISE EXCEPTION 'Garden list leaked another owner';
    END IF;
    v_result := public.app_session_action(repeat('a',64),'gardens.get',v_garden_b);
    IF v_result->>'error' IS DISTINCT FROM 'not_found' THEN RAISE EXCEPTION 'Cross-user read allowed'; END IF;
    v_result := public.app_session_action(repeat('a',64),'gardens.get',v_garden_a);
    IF v_result->'entry'->>'garden_entry_id' IS DISTINCT FROM v_garden_a::text THEN RAISE EXCEPTION 'Own read failed'; END IF;

    v_result := public.app_session_action(repeat('f',64),'session.status',NULL);
    IF v_result->>'error' IS DISTINCT FROM 'invalid_session' THEN RAISE EXCEPTION 'Unknown session allowed'; END IF;

    INSERT INTO public.app_sessions(user_id,token_hash,created_at,expires_at)
    VALUES(v_a,repeat('e',64),clock_timestamp()-interval '2 hours',clock_timestamp()-interval '1 hour');
    v_result := public.app_session_action(repeat('e',64),'session.status',NULL);
    IF v_result->>'error' IS DISTINCT FROM 'invalid_session' THEN RAISE EXCEPTION 'Expired session allowed'; END IF;

    v_result := public.issue_telegram_session(9007199254740001,'Synthetic A',repeat('3',64),v_second_hash,v_now);
    v_result := public.app_session_action(repeat('a',64),'session.logout',NULL);
    IF v_result->>'success' IS DISTINCT FROM 'true' THEN RAISE EXCEPTION 'Logout failed'; END IF;
    v_result := public.app_session_action(repeat('a',64),'session.status',NULL);
    IF v_result->>'error' IS DISTINCT FROM 'invalid_session' THEN RAISE EXCEPTION 'Revoked session allowed'; END IF;
    v_result := public.app_session_action(v_second_hash,'session.status',NULL);
    IF v_result->>'user_id' IS DISTINCT FROM v_a::text THEN RAISE EXCEPTION 'Logout revoked wrong session'; END IF;
    v_result := public.app_session_action(v_second_hash,'session.logout_all',NULL);
    v_result := public.app_session_action(v_second_hash,'session.status',NULL);
    IF v_result->>'error' IS DISTINCT FROM 'invalid_session' THEN RAISE EXCEPTION 'Logout-all failed'; END IF;
    v_result := public.app_session_action(repeat('b',64),'session.status',NULL);
    IF v_result->>'user_id' IS DISTINCT FROM v_b::text THEN RAISE EXCEPTION 'Logout-all affected other user'; END IF;

    FOR i IN 1..9 LOOP
        v_result := public.issue_telegram_session(9007199254740002,'Synthetic B',lpad(i::text,64,'4'),lpad(i::text,64,'5'),v_now);
        IF v_result ? 'error' THEN RAISE EXCEPTION 'Premature rate limit'; END IF;
    END LOOP;
    v_result := public.issue_telegram_session(9007199254740002,'Synthetic B',repeat('6',64),repeat('7',64),v_now);
    IF v_result->>'error' IS DISTINCT FROM 'session_rate_limited' THEN RAISE EXCEPTION 'Rate limit failed'; END IF;
    v_result := public.issue_telegram_session(9007199254740002,'Synthetic B',repeat('8',64),repeat('9',64),v_now-301);
    IF v_result->>'error' IS DISTINCT FROM 'invalid_telegram_data' THEN RAISE EXCEPTION 'SQL freshness failed'; END IF;

    IF has_function_privilege('anon','public.issue_telegram_session(bigint,text,text,text,bigint)','EXECUTE') OR
       has_function_privilege('authenticated','public.app_session_action(text,text,uuid)','EXECUTE') THEN
        RAISE EXCEPTION 'Client role can call privileged RPC';
    END IF;
END;
$$;

SELECT 'session_database_checks_passed' AS result;
ROLLBACK;
