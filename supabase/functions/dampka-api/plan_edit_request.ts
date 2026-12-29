import { HttpError } from "../_shared/http.ts";

const uuid = /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/;
export function planEditArguments(body: Record<string, unknown>) {
  const keys = ['action', 'operation_id', 'garden_entry_id', 'expected_tasks', 'tasks'];
  const validId = (id: unknown) => typeof id === 'string' && id.length === 36 && uuid.test(id);
  function tasks(value: unknown) {
    if (!Array.isArray(value) || value.length > 1000) throw new HttpError(400, 'invalid_request');
    for (const task of value) {
      if (task === null || typeof task !== 'object' || Array.isArray(task) ||
          Object.keys(task).length !== 2 || !validId(task.garden_task_id) ||
          typeof task.description !== 'string' || task.description.trim().length === 0 ||
          [...task.description].length > 2000 || /[\u0000\uD800-\uDFFF]/u.test(task.description)) {
        throw new HttpError(400, 'invalid_request');
      }
    }
    if (new Set(value.map(t => t.garden_task_id)).size !== value.length) throw new HttpError(400, 'invalid_request');
    return value.map(t => ({ garden_task_id: t.garden_task_id, description: t.description }));
  }
  if (Object.keys(body).some(key => !keys.includes(key)) ||
      !validId(body.operation_id) || !validId(body.garden_entry_id)) throw new HttpError(400, 'invalid_request');
  const expected = tasks(body.expected_tasks), next = tasks(body.tasks);
  return { p_operation_id: body.operation_id, p_garden_entry_id: body.garden_entry_id,
    p_expected_tasks: expected, p_tasks: next };
}
