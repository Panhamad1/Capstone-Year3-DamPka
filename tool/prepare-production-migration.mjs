import { mkdir, readFile, writeFile } from "node:fs/promises";
import { pathToFileURL } from "node:url";

const database = new URL("../supabase/", import.meta.url);

function replaceRule(sql, before, after) {
  if (!sql.includes(before)) throw new Error(`Missing expected migration rule: ${before}`);
  return sql.replace(before, after);
}

export async function productionMigration() {
  const ordered = [
    "production/preflight.sql",
    "drafts/catalogue_reader.sql",
    "production/policies.sql",
    "production/profiles.sql",
    "drafts/garden_create_staging.sql",
    "drafts/garden_plan_edit_staging.sql",
    "drafts/garden_plan_membership_staging.sql",
    "drafts/garden_care_staging.sql",
    "drafts/garden_management_staging.sql",
    "drafts/garden_items_history_staging.sql",
    "drafts/garden_dashboard_staging.sql",
    "drafts/garden_photos_staging.sql",
  ];
  const parts = await Promise.all(ordered.map(async (path) => {
    let sql = (await readFile(new URL(path, database), "utf8")).replaceAll("\r\n", "\n").trim();
    if (path.startsWith("drafts/")) {
      const block = /\nBEGIN;\n([\s\S]+)\nCOMMIT;$/.exec(sql);
      if (!block) throw new Error(`Unexpected migration boundaries in ${path}`);
      sql = block[1].trim();
    }
    if (path === "drafts/garden_photos_staging.sql") {
      const start = sql.indexOf("CREATE TABLE public.garden_photos (");
      if (start < 0) throw new Error("Missing photo journal table definition");
      // Keep any pre-existing production photo table intact.
      sql = sql.slice(start).replaceAll("public.garden_photos", "public.garden_private_photos")
        .replace("CREATE INDEX garden_photos_entry_idx", "CREATE INDEX garden_private_photos_entry_idx");
    }
    if (path === "drafts/garden_create_staging.sql") {
      sql = replaceRule(sql, "s.applies IS TRUE", "s.applies IS TRUE AND s.research_status = 'VERIFIED'");
      sql = replaceRule(sql, "t.review_status = 'VERIFIED'", "t.review_status = 'VERIFIED' AND t.research_status = 'VERIFIED'");
    }
    if (path === "drafts/garden_management_staging.sql") {
      sql = replaceRule(sql, "AND s.applies)", "AND s.applies AND s.research_status = 'VERIFIED')");
      sql = replaceRule(sql, "AND applies)", "AND applies AND research_status = 'VERIFIED')");
    }
    return `-- ${path}\n${sql}`;
  }));
  return `-- Review against the production baseline before execution. No catalogue import or fixtures.\nBEGIN;\n\n${parts.join("\n\n")}\n\nCOMMIT;\n`;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const output = new URL("../build/capstone-production-migration/", import.meta.url);
  await mkdir(output, { recursive: true });
  await writeFile(new URL("capstone.sql", output), await productionMigration());
  await writeFile(new URL("private-bucket.json", output), await readFile(new URL("production/private-bucket.json", database)));
  console.log("Prepared production migration and Storage configuration locally.");
}
