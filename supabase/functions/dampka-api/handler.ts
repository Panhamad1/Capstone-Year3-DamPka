import type { Rpc, Settings } from "../_shared/backend.ts";
import { sha256 } from "../_shared/crypto.ts";
import { cors, failure, HttpError, readJson, response } from "../_shared/http.ts";
import { planEditArguments } from "./plan_edit_request.ts";

const actions = new Set(["session.status", "session.logout", "session.logout_all", "gardens.list", "gardens.get"]);
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const createKeys = new Set(["action", "operation_id", "plant_id", "start_date", "nickname", "stage_id", "check_days", "conditions"]);
const conditionKeys = new Set(["climate_option", "growing_place", "sunlight_option", "pot_size", "potting_mix", "rain_exposure"]);
const localOrigin = "http://127.0.0.1:7357";

function isUuid(value: unknown): value is string {
  return typeof value === "string" && value.length === 36 && uuid.test(value);
}

function isId(value: unknown): value is string {
  return typeof value === "string" && /^[A-Za-z0-9][A-Za-z0-9_-]{0,79}$/.test(value) && value === value.trim();
}

function boundedText(value: unknown, max: number): value is string {
  return typeof value === "string" && [...value].length <= max && !/[\u0000\uD800-\uDFFF]/u.test(value);
}

function isDate(value: unknown): value is string {
  if (typeof value !== "string" || value.length !== 10 || !/^\d{4}-\d{2}-\d{2}$/.test(value) ||
      value.startsWith("0000-")) return false;
  const parsed = new Date(`${value}T00:00:00Z`);
  return Number.isFinite(parsed.getTime()) && parsed.toISOString().slice(0, 10) === value;
}

function createArguments(body: Record<string, unknown>) {
  const { operation_id, plant_id, start_date, nickname = null, stage_id = null, check_days = null, conditions = {} } = body;
  if (Object.keys(body).some((key) => !createKeys.has(key)) ||
      !isUuid(operation_id) || !isId(plant_id) || !isDate(start_date) ||
      (nickname !== null && !boundedText(nickname, 100)) || (stage_id !== null && !isId(stage_id)) ||
      (check_days !== null && (typeof check_days !== "number" || !Number.isInteger(check_days) ||
        check_days < 1 || check_days > 3650)) ||
      conditions === null || typeof conditions !== "object" || Array.isArray(conditions)) {
    throw new HttpError(400, "invalid_request");
  }
  for (const [key, value] of Object.entries(conditions)) {
    if (!conditionKeys.has(key) || !boundedText(value, 200) ||
        (key === "growing_place" && !["Indoor", "Balcony", "Outdoor"].includes(value))) {
      throw new HttpError(400, "invalid_request");
    }
  }
  return {
    p_operation_id: operation_id, p_plant_id: plant_id, p_start_date: start_date,
    p_nickname: nickname, p_stage_id: stage_id, p_check_days: check_days, p_conditions: conditions,
  };
}

export function apiHandler(
  config: Pick<Settings, "allowedOrigins">,
  rpc: Rpc,
  { staging = false, fullGarden = staging }: { staging?: boolean; fullGarden?: boolean } = {},
) {
  return async (request: Request): Promise<Response> => {
    let headers: Record<string, string> = {};
    try {
      headers = cors(request, config.allowedOrigins, staging ? localOrigin : undefined);
      if (request.method === "OPTIONS") return new Response(null, { status: 204, headers });
      if (request.method !== "POST") throw new HttpError(405, "method_not_allowed");
      const authorization = request.headers.get("authorization") ?? "";
      // 32 random bytes encoded as unpadded base64url always occupy 43 characters.
      const match = /^Bearer ([A-Za-z0-9_-]{43})$/i.exec(authorization);
      if (!match) throw new HttpError(401, "invalid_session");
      const body = await readJson(request);
      if(fullGarden&&body.action==='gardens.list'){
        if(Object.keys(body).length!==1)throw new HttpError(400,'invalid_request');
        const result=await rpc('read_garden_dashboard',{p_token_hash:await sha256(match[1])}) as Record<string,unknown>;
        if(result?.error==='invalid_session')throw new HttpError(401,'invalid_session');
        if(!result||result.error||!Array.isArray(result.entries)||!Array.isArray(result.reminders))throw new HttpError(503,'operation_failed');
        return response({entries:result.entries,reminders:result.reminders},200,headers);
      }
      if(fullGarden && body.action==='gardens.history'){
        const offset=body.offset??0;
        if(Object.keys(body).some(k=>!['action','garden_entry_id','offset'].includes(k))||!isUuid(body.garden_entry_id)||
          !Number.isInteger(offset)||(offset as number)<0||(offset as number)>9999999)throw new HttpError(400,'invalid_request');
        const result=await rpc('read_garden_history',{p_token_hash:await sha256(match[1]),p_garden_entry_id:body.garden_entry_id,
          p_offset:offset}) as Record<string,unknown>;
        if(result?.error==='invalid_session')throw new HttpError(401,'invalid_session');
        if(result?.error==='not_found')throw new HttpError(404,'not_found');
        if(!result||result.error||!Array.isArray(result.records)||result.records.length>20)throw new HttpError(503,'operation_failed');
        return response({records:result.records,next_offset:result.next_offset},200,headers);
      }
      if (fullGarden && body.action === "reminders.list") {
        if (Object.keys(body).length !== 1) throw new HttpError(400,"invalid_request");
        const result = await rpc("read_named_garden_reminders",{p_token_hash:await sha256(match[1])}) as Record<string,unknown> | null;
        if (result?.error === "invalid_session") throw new HttpError(401,"invalid_session");
        if (!result || result.error || !Array.isArray(result.reminders) || result.reminders.length > 1000) {
          throw new HttpError(503,"operation_failed");
        }
        return response({reminders:result.reminders},200,headers);
      }
      if (fullGarden && ["gardens.care.get","gardens.care.save","gardens.entry.save"].includes(body.action as string)) {
        const write = body.action !== "gardens.care.get";
        const management = body.action === "gardens.entry.save";
        const keys = write ? ["action","garden_entry_id","operation_id","expected_revision","kind","payload"]
          : ["action","garden_entry_id"];
        if (Object.keys(body).some(key => !keys.includes(key)) || !isUuid(body.garden_entry_id) ||
            (write && (!isUuid(body.operation_id) || !Number.isInteger(body.expected_revision) ||
              (body.expected_revision as number) < 0 || (body.expected_revision as number) > 2147483647 ||
              !(management ? ["settings","delete","item.create"] : ["note","status","task.schedule","task.complete","record"]).includes(body.kind as string) ||
              !body.payload || typeof body.payload !== "object" || Array.isArray(body.payload)))) {
          throw new HttpError(400, "invalid_request");
        }
        const result = await rpc(write ? (management ? (body.kind==='item.create'?'create_garden_item':"manage_garden_entry") : "mutate_garden_care") : "read_named_garden_workspace", {
          p_token_hash: await sha256(match[1]), p_garden_entry_id: body.garden_entry_id,
          ...(write ? {p_operation_id:body.operation_id,p_expected_revision:body.expected_revision,
            p_kind:body.kind,p_payload:body.payload} : {}),
        }) as Record<string, unknown> | null;
        const code = result?.error;
        if (code === "invalid_session") throw new HttpError(401, code);
        if (code === "not_found") throw new HttpError(404, code);
        if (code === "plan_conflict" || code === "operation_conflict") throw new HttpError(409, code);
        if (code === "invalid_request" || code === "invalid_stage") throw new HttpError(400, code);
        if (code !== undefined || !result || (write && (result.success !== true || result.garden_entry_id !== body.garden_entry_id))) {
          throw new HttpError(503, "operation_failed");
        }
        return response(write ? {success:true,garden_entry_id:result.garden_entry_id} : result, 200, headers);
      }
      if (fullGarden && body.action === "gardens.plan.save") {
        const args = planEditArguments(body);
        const result = await rpc("edit_garden_plan", {
          ...args, p_token_hash: await sha256(match[1]),
        }) as Record<string, unknown> | null;
        const code = result?.error;
        if (code === "invalid_session") throw new HttpError(401, code);
        if (code === "not_found") throw new HttpError(404, code);
        if (code === "plan_conflict" || code === "operation_conflict") throw new HttpError(409, code);
        if (code === "invalid_request") throw new HttpError(400, code);
        if (code !== undefined || result?.success !== true || result.garden_entry_id !== args.p_garden_entry_id) {
          throw new HttpError(503, "operation_failed");
        }
        return response({ success: true, garden_entry_id: result.garden_entry_id }, 200, headers);
      }
      if (fullGarden && body.action === "gardens.create") {
        const args = createArguments(body);
        const result = await rpc("create_garden_entry", {
          ...args, p_token_hash: await sha256(match[1]),
        }) as Record<string, unknown> | null;
        const code = result?.error;
        if (code === "invalid_session") throw new HttpError(401, code);
        if (code === "plant_not_found") throw new HttpError(404, code);
        if (code === "operation_conflict") throw new HttpError(409, code);
        if (code === "invalid_request" || code === "invalid_stage") throw new HttpError(400, code);
        if (code !== undefined || !isUuid(result?.garden_entry_id)) {
          throw new HttpError(503, "operation_failed");
        }
        return response({ garden_entry_id: result.garden_entry_id }, 200, headers);
      }
      if (typeof body.action !== "string" || !actions.has(body.action)) {
        throw new HttpError(400, "unsupported_action");
      }
      const allowedKeys = body.action === "gardens.get" ? ["action", "garden_entry_id"] : ["action"];
      if (Object.keys(body).some((key) => !allowedKeys.includes(key))) {
        throw new HttpError(400, "invalid_request");
      }
      if (body.action === "gardens.get" && !isUuid(body.garden_entry_id)) {
        throw new HttpError(400, "invalid_request");
      }
      const result = await rpc("app_session_action", {
        p_token_hash: await sha256(match[1]),
        p_action: body.action,
        p_garden_entry_id: body.garden_entry_id ?? null,
      }) as Record<string, unknown>;
      if (result.error === "invalid_session") throw new HttpError(401, "invalid_session");
      if (result.error === "not_found") throw new HttpError(404, "not_found");
      if (result.error) throw new HttpError(503, "operation_failed");
      return response(result, 200, headers);
    } catch (error) {
      return failure(error, headers);
    }
  };
}
