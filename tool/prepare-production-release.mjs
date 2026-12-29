import { createHash } from "node:crypto";
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { pathToFileURL } from "node:url";
import { prepareProductionCatalogue } from "./prepare-production-catalogue.mjs";
import { productionMigration } from "./prepare-production-migration.mjs";

const root = new URL("../", import.meta.url);
const hash = (content) => createHash("sha256").update(content).digest("hex");
const json = (value) => JSON.stringify(value, null, 2) + "\n";

function body(sql) {
  const transaction = /^(?:--[^\n]*\n)*BEGIN;\n([\s\S]+)\nCOMMIT;\s*$/.exec(sql.replaceAll("\r\n", "\n"));
  if (!transaction) throw new Error("Expected one outer transaction");
  return transaction[1].trim();
}

export async function prepareProductionRelease(bundle) {
  const [catalogue, migration, approval, bucket] = await Promise.all([
    prepareProductionCatalogue(bundle),
    productionMigration(),
    readFile(new URL("supabase/production/catalogue-approval.json", root), "utf8").then(JSON.parse),
    readFile(new URL("supabase/production/private-bucket.json", root), "utf8").then(JSON.parse),
  ]);
  if (approval.payload_sha256 !== catalogue.sha256 || approval.catalogue_images !== "placeholders") {
    throw new Error("Workbook payload or image policy differs from the approved version");
  }
  if (bucket.id !== "dampka-private-garden" || bucket.name !== bucket.id || bucket.public !== false ||
      bucket.file_size_limit !== 5242880 || bucket.allowed_mime_types.join(",") !== "image/jpeg,image/png") {
    throw new Error("Unexpected private bucket configuration");
  }
  const releaseMarker = "DAMPKA_RELEASE_FINGERPRINT";
  const template = `-- Prepared locally. Separate rollout authorization is required before execution.
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';
DO $release$
BEGIN
  IF current_setting('dampka.authorized_release_sha256', true) IS DISTINCT FROM '${releaseMarker}' THEN
    RAISE EXCEPTION 'Explicit rollout authorization for this release bundle is required';
  END IF;
  IF NOT EXISTS (
    SELECT FROM storage.buckets WHERE id = '${bucket.id}' AND name = id AND public IS FALSE
      AND file_size_limit = ${bucket.file_size_limit}
      AND cardinality(allowed_mime_types) = 2
      AND allowed_mime_types @> ARRAY['image/jpeg','image/png']::text[]
  ) THEN RAISE EXCEPTION 'Private garden bucket is missing or misconfigured'; END IF;
  LOCK TABLE public.plant_photos IN SHARE MODE;
  IF EXISTS (SELECT FROM public.plant_photos WHERE is_approved_for_publication) THEN
    RAISE EXCEPTION 'The approved release uses catalogue placeholders only';
  END IF;
END $release$;

${body(migration)}

SELECT set_config('dampka.approved_catalogue_sha256', '${catalogue.sha256}', true);
${body(catalogue.sql)}
COMMIT;
`;
  const releaseId = hash(json({ sql: template, private_bucket: bucket, approval }));
  const sql = template.replace(releaseMarker, releaseId);
  return { sql, bucket, catalogue, approval, releaseId };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const input = process.argv[2];
  if (!input) throw new Error("Supply the validated workbook bundle path");
  const result = await prepareProductionRelease(JSON.parse((await readFile(input, "utf8")).replace(/^\uFEFF/, "")));
  const files = {
    "database-after-rollout-approval.sql": result.sql,
    "private-bucket.json": json(result.bucket),
    "catalogue-payload.json": result.catalogue.json,
    "catalogue-approval.json": json(result.approval),
  };
  const manifest = { release_sha256: result.releaseId, catalogue_sha256: result.catalogue.sha256,
    catalogue_images: result.approval.catalogue_images, counts: result.catalogue.counts,
    rollout_authorization: "pending", files: Object.fromEntries(Object.entries(files).map(([name, content]) => [name, hash(content)])) };
  const output = new URL("build/capstone-production-release/", root);
  await mkdir(output, { recursive: true });
  await Promise.all(Object.entries({ ...files, "manifest.json": json(manifest) })
    .map(([name, content]) => writeFile(new URL(name, output), content)));
  console.log("Prepared local release bundle. No network or database operations were performed.");
  console.log(json(manifest));
}
