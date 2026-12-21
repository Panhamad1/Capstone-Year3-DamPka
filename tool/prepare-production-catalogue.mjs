import { createHash } from "node:crypto";
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { pathToFileURL } from "node:url";
import { validateWorkbook } from "../supabase/tools/catalogue_workbook_import.ts";

export async function prepareProductionCatalogue(bundle) {
  const data = validateWorkbook(bundle);
  const payload = {
    source_url: bundle.source_url,
    profiles: data.profiles.map(({ plant_id, common_name, scientific_name, accepted_name_or_alias,
      khmer_name, category, difficulty, profile_content }) => ({ plant_id, common_name, scientific_name,
      accepted_name_or_alias, khmer_name, category, difficulty, profile_content })),
    care: data.care.map(({ plant_id, item_type, sequence, description, care_task, schedule_policy,
      source_url, source_research_row, research_notes, review_status }) => ({ plant_id, item_type, sequence,
      description, care_task, schedule_policy, source_url, source_research_row, research_notes, review_status })),
    stages: data.stages.map(({ plant_id, stage_id, applies }) => ({ plant_id, stage_id, applies: applies === "YES" })),
  };
  if (payload.profiles.some(({ profile_content }) => profile_content === null)) throw new Error("Missing profile content");
  if (new Set(payload.care.map(({ plant_id, item_type, sequence }) => `${plant_id}/${item_type}/${sequence}`)).size !== payload.care.length) {
    throw new Error("Duplicate care template key");
  }
  const json = JSON.stringify(payload);
  const sha256 = createHash("sha256").update(json).digest("hex");
  const tag = "$dampka_catalogue$";
  if (json.includes(tag) || json.includes("$dampka_import$")) {
    throw new Error("Workbook contains a reserved SQL delimiter");
  }
  const template = await readFile(new URL("../supabase/production/import-catalogue.sql", import.meta.url), "utf8");
  const sql = template.replace("/* APPROVED_PAYLOAD */", () => `${tag}${json}${tag}::text`);
  return { json, sha256, sql, counts: {
    plants: payload.profiles.length,
    care_templates: payload.care.length,
    stage_mappings: payload.stages.length,
    problems: payload.profiles.reduce((count, row) => count + row.profile_content.problems.length, 0),
    source_references: payload.profiles.reduce((count, row) => count + row.profile_content.sources.length, 0),
    photos: 0,
  } };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const input = process.argv[2];
  if (!input) throw new Error("Supply the validated workbook bundle path");
  const bundle = JSON.parse((await readFile(input, "utf8")).replace(/^\uFEFF/, ""));
  const prepared = await prepareProductionCatalogue(bundle);
  const output = new URL("../build/capstone-production-catalogue/", import.meta.url);
  await mkdir(output, { recursive: true });
  await Promise.all([
    writeFile(new URL("review-payload.json", output), prepared.json),
    writeFile(new URL("import-after-approval.sql", output), prepared.sql),
    writeFile(new URL("review-summary.json", output), JSON.stringify({ sha256: prepared.sha256, counts: prepared.counts }, null, 2) + "\n"),
  ]);
  console.log(JSON.stringify({ sha256: prepared.sha256, ...prepared.counts }));
}
