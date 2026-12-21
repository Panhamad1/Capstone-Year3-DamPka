-- Staging only. Human-readable plant context and explicit setup reminder choices.
BEGIN;
GRANT SELECT(common_name,scientific_name) ON public.plants TO service_role;
CREATE FUNCTION public.read_named_garden_reminders(p_token_hash text) RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE v_base jsonb;v_items jsonb;
BEGIN
    v_base:=public.read_garden_reminders(p_token_hash);
    IF v_base->>'error' IS NOT NULL THEN RETURN v_base; END IF;
    SELECT coalesce(jsonb_agg(r.value||jsonb_build_object('entry',(r.value->'entry')||jsonb_build_object(
      'common_name',p.common_name,'scientific_name',p.scientific_name)) ORDER BY r.position),'[]') INTO v_items
      FROM jsonb_array_elements(v_base->'reminders') WITH ORDINALITY r(value,position)
      JOIN public.plants p ON p.plant_id=r.value->'entry'->>'plant_id';
    RETURN jsonb_build_object('reminders',v_items);
END $$;
CREATE FUNCTION public.read_garden_dashboard(p_token_hash text) RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE v_base jsonb;v_entries jsonb;v_reminders jsonb;
BEGIN
    v_base:=public.app_session_action(p_token_hash,'gardens.list',NULL);
    IF v_base->>'error' IS NOT NULL THEN RETURN v_base; END IF;
    SELECT coalesce(jsonb_agg(e.value||jsonb_build_object('common_name',p.common_name,'scientific_name',p.scientific_name)
        ORDER BY e.position),'[]') INTO v_entries FROM jsonb_array_elements(v_base->'entries') WITH ORDINALITY e(value,position)
        JOIN public.plants p ON p.plant_id=e.value->>'plant_id';
    v_reminders:=public.read_named_garden_reminders(p_token_hash);
    IF v_reminders->>'error' IS NOT NULL THEN RETURN v_reminders; END IF;
    RETURN jsonb_build_object('entries',v_entries,'reminders',v_reminders->'reminders');
END $$;
CREATE FUNCTION public.read_named_garden_workspace(p_token_hash text,p_garden_entry_id uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE v_base jsonb;v_name jsonb;
BEGIN
    v_base:=public.read_garden_overview(p_token_hash,p_garden_entry_id);
    IF v_base->>'error' IS NOT NULL THEN RETURN v_base; END IF;
    SELECT jsonb_build_object('common_name',p.common_name,'scientific_name',p.scientific_name) INTO v_name
        FROM public.garden_entries e JOIN public.plants p USING(plant_id) WHERE e.garden_entry_id=p_garden_entry_id;
    RETURN v_base||jsonb_build_object('entry',(v_base->'entry')||v_name);
END $$;
CREATE FUNCTION private.install_chosen_soil_check() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
BEGIN
    IF NEW.custom_soil_check_days IS NOT NULL THEN
        IF NEW.custom_soil_check_days>3650 THEN RAISE EXCEPTION 'Unsupported personal interval' USING ERRCODE='23514'; END IF;
        INSERT INTO public.garden_tasks(garden_entry_id,item_type,care_task,description,sort_order,interval_days,reminder_enabled,record_kind)
            VALUES(NEW.garden_entry_id,'Care task','Other','Check soil or roots. Watering is a separate action.',1001,
              NEW.custom_soil_check_days,true,'check');
    END IF;
    RETURN NULL;
END $$;
REVOKE ALL ON FUNCTION private.install_chosen_soil_check() FROM PUBLIC;
CREATE TRIGGER garden_chosen_soil_check AFTER INSERT ON public.garden_settings FOR EACH ROW EXECUTE FUNCTION private.install_chosen_soil_check();
REVOKE ALL ON FUNCTION public.read_named_garden_reminders(text),public.read_garden_dashboard(text),public.read_named_garden_workspace(text,uuid)
    FROM PUBLIC,anon,authenticated,dampka_catalogue_reader;
GRANT EXECUTE ON FUNCTION public.read_named_garden_reminders(text),public.read_garden_dashboard(text),public.read_named_garden_workspace(text,uuid) TO service_role;
COMMIT;
