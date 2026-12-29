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

// Existing sites need only this additive upgrade, never a replay of the baseline.
export async function photoLimitUpgrade({ staging = false } = {}) {
  const source = (await readFile(new URL("drafts/garden_photos_staging.sql", database), "utf8")).replaceAll("\r\n", "\n");
  const functions = ["garden_photo_action", "garden_photo_cleanup_jobs"].map((name) => {
    const start = source.indexOf("CREATE OR REPLACE FUNCTION public." + name + "(");
    const end = source.indexOf("$$;", start);
    if (start < 0 || end < 0) throw new Error("Missing photo function " + name);
    return source.slice(start, end + 3);
  }).join("\n");
  const table = staging ? "public.garden_photos" : "public.garden_private_photos";
  return `BEGIN;
SET LOCAL lock_timeout = '5s';
-- Fail before changing anything if the expected journal is absent.
SELECT photo_id,byte_size FROM ${table} LIMIT 0;
ALTER TABLE private.garden_photo_requests ADD COLUMN IF NOT EXISTS upload_reserved_at timestamptz;
CREATE INDEX IF NOT EXISTS garden_upload_window_idx ON private.garden_photo_requests(user_id,upload_reserved_at)
    WHERE upload_reserved_at IS NOT NULL;
${functions.replaceAll("public.garden_photos", table)}
COMMIT;
`;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const output = new URL("../build/capstone-production-migration/", import.meta.url);
  await mkdir(output, { recursive: true });
  await writeFile(new URL("capstone.sql", output), await productionMigration());
  await writeFile(new URL("photo-limits.sql", output), await photoLimitUpgrade());
  await writeFile(new URL("photo-limits-staging.sql", output), await photoLimitUpgrade({ staging: true }));
  await writeFile(new URL("private-bucket.json", output), await readFile(new URL("production/private-bucket.json", database)));
  console.log("Prepared production migration and Storage configuration locally.");
}
