import { HttpError } from "./http.ts";

// Public filter values match Flutter's plant_summary.dart contract.
export const plantLibraryCategories = Object.freeze([
  "Indoor (on table)",
  "Indoor (on floor)",
  "Balcony (edible / herb)",
  "Balcony (flowers/vines)",
  "Other",
]);
export const plantLibraryDifficulties = Object.freeze(["Easy", "Medium", "Hard"]);

export type PlantLibraryRequest = Readonly<{
  action: "list";
  query: string;
  category: string | null;
  difficulty: string | null;
  limit: number;
  offset: number;
}>;

const fields = ["action", "query", "category", "difficulty", "limit", "offset"];

/** Validate the explicit JSON shape already sent by PlantLibraryApi.
 * No database access, publication decision or authentication happens here.
 */
export function parsePlantLibraryRequest(value: unknown): PlantLibraryRequest {
  const invalid = (): never => { throw new HttpError(400, "invalid_request"); };
  if (value === null || typeof value !== "object" || Array.isArray(value)) return invalid();
  const input = value as Record<string, unknown>;
  if (Object.keys(input).length !== fields.length ||
      fields.some((key) => !Object.hasOwn(input, key))) return invalid();
  if (input.action !== "list" || typeof input.query !== "string") return invalid();
  const query = input.query.trim();
  if (Array.from(query).length > 100) return invalid();
  if (input.category !== null &&
      (typeof input.category !== "string" || !plantLibraryCategories.includes(input.category))) return invalid();
  if (input.difficulty !== null &&
      (typeof input.difficulty !== "string" || !plantLibraryDifficulties.includes(input.difficulty))) return invalid();
  if (typeof input.limit !== "number" || !Number.isSafeInteger(input.limit) ||
      input.limit < 1 || input.limit > 50) return invalid();
  if (typeof input.offset !== "number" || !Number.isSafeInteger(input.offset) ||
      input.offset < 0) return invalid();
  return Object.freeze({
    action: "list",
    query,
    category: input.category as string | null,
    difficulty: input.difficulty as string | null,
    limit: input.limit,
    offset: input.offset,
  });
}
