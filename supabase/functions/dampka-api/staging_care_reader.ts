import type { Rpc, Settings } from "../_shared/backend.ts";
import { HttpError } from "../_shared/http.ts";

// Only the local staging entrypoint installs this reader. Ownership is checked
// before the privileged task read and again before releasing the snapshot.
export function stagingCareReader(config: Settings, rpc: Rpc, request = fetch): Rpc {
  return async (name, args) => {
    const result = await rpc(name, args) as Record<string, any>;
    if (name !== "app_session_action" || args.p_action !== "gardens.get" || result.error) return result;
    const id = result.entry?.garden_entry_id;
    if (id !== args.p_garden_entry_id || typeof id !== "string") {
      throw new HttpError(503, "operation_failed");
    }
    const url = new URL(`${config.supabaseUrl}/rest/v1/garden_tasks`);
    url.searchParams.set("garden_entry_id", `eq.${id}`);
    url.searchParams.set("select", "garden_task_id,item_type,description,sort_order,reminder_enabled,is_done");
    url.searchParams.set("order", "sort_order.asc,garden_task_id.asc");
    url.searchParams.set("limit", "1001");
    const response = await request(url, {
      headers: {
        apikey: config.serviceKey,
        ...(config.serviceKey.startsWith("sb_secret_") ? {} : { Authorization: `Bearer ${config.serviceKey}` }),
      },
      signal: AbortSignal.timeout(10000),
      redirect: "error",
    });
    if (!response.ok) throw new HttpError(503, "database_unavailable");
    const tasks = await response.json();
    if (!Array.isArray(tasks) || tasks.length > 1000) throw new HttpError(503, "operation_failed");
    const confirmed = await rpc(name, args) as Record<string, any>;
    if (confirmed.error) return confirmed;
    if (confirmed.entry?.garden_entry_id !== id) throw new HttpError(503, "operation_failed");
    return { entry: confirmed.entry, tasks: tasks.map((task) => ({
      garden_task_id: task.garden_task_id, item_type: task.item_type, description: task.description,
      reminder_enabled: task.reminder_enabled, is_done: task.is_done,
    })) };
  };
}
