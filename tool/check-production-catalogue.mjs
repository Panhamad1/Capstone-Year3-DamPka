import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { PGlite } from "../build/catalogue-sql-test/node_modules/@electric-sql/pglite/dist/index.js";
import { prepareProductionRelease } from "./prepare-production-release.mjs";
import { createPlantLibraryReader } from "../supabase/functions/plant-library/reader.ts";
import { apiHandler } from "../supabase/functions/dampka-api/handler.ts";
import { sha256 } from "../supabase/functions/_shared/crypto.ts";
import { cleanStagingPhotos, productionPhotoStorage, stagingPhotoHandler } from "../supabase/functions/dampka-api/staging_photos.ts";

const readJson = async (path) => JSON.parse((await readFile(path, "utf8")).replace(/^\uFEFF/, ""));
const [bundlePath, metadataPath] = process.argv.slice(2);
const metadata = await readJson(metadataPath);
const release = await prepareProductionRelease(await readJson(bundlePath));
const prepared = release.catalogue;
const data = JSON.parse(prepared.json);
const quote = (name) => `"${name.replaceAll('"', '""')}"`;
const db = new PGlite();
const count = async (sql) => (await db.query(sql)).rows[0].n;
const origin = "https://dampka.netlify.app";
const owner = "a".repeat(43);
const other = "b".repeat(43);
const op = (n) => `a0000000-0000-4000-8000-${String(n).padStart(12, "0")}`;
const request = (body, token) => new Request(`${origin}/test`, {
  method: "POST", headers: { Origin: origin, "Content-Type": "application/json",
    ...(token ? { Authorization: `Bearer ${token}` } : {}) }, body: JSON.stringify(body),
});

try {
  await db.exec(`CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role BYPASSRLS;
    CREATE SCHEMA storage; CREATE TABLE storage.objects(bucket_id text);
    CREATE TABLE storage.buckets(id text PRIMARY KEY, name text, public boolean,
      file_size_limit bigint, allowed_mime_types text[]);
    ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;
    GRANT USAGE ON SCHEMA storage TO anon,authenticated;
    GRANT SELECT ON storage.objects TO anon,authenticated;
    CREATE POLICY local_open_access ON storage.objects FOR SELECT TO anon,authenticated USING(true);
    CREATE TABLE public.plant_sources(plant_source_id bigint PRIMARY KEY);`);
  for (const table of new Set(metadata.tables.map((row) => row.table_name))) {
    const columns = metadata.tables.filter((row) => row.table_name === table).map((column) => {
      const defaultValue = column.is_identity === "YES" ? " GENERATED ALWAYS AS IDENTITY" :
        column.column_default ? ` DEFAULT ${column.column_default}` : "";
      const required = column.is_nullable === "NO" ? " NOT NULL" : "";
      return `${quote(column.column_name)} ${column.type}${defaultValue}${required}`;
    });
    await db.exec(`CREATE TABLE public.${quote(table)} (${columns.join(", ")})`);
  }
  const foreign = (constraint) => Number(constraint.definition.startsWith("FOREIGN KEY"));
  for (const constraint of [...metadata.constraints].sort((a, b) => foreign(a) - foreign(b))) {
    await db.exec(`ALTER TABLE public.${quote(constraint.relname)} ADD CONSTRAINT ${quote(constraint.conname)} ${constraint.definition}`);
  }
  for (const table of metadata.security.filter((row) => row.schema === "public" && row.rls)) {
    await db.exec(`ALTER TABLE public.${quote(table.relname)} ENABLE ROW LEVEL SECURITY`);
  }
  for (const grant of metadata.grants) {
    assert.match(grant.privilege_type, /^(SELECT|INSERT|UPDATE|DELETE|TRUNCATE|REFERENCES|TRIGGER)$/);
    await db.exec(`GRANT ${grant.privilege_type} ON public.${quote(grant.table_name)} TO service_role`);
  }
  await db.exec(await readFile(new URL("../supabase/migrations/20261128202412_telegram_session_security.sql", import.meta.url), "utf8"));
  await db.query(`INSERT INTO public.plants(plant_id,common_name,scientific_name,category,draft_status)
    SELECT plant_id,common_name,scientific_name,category,'Review pending'
    FROM jsonb_to_recordset($1::jsonb) p(plant_id text,common_name text,scientific_name text,category text)`, [JSON.stringify(data.profiles)]);
  await db.query(`INSERT INTO public.plant_care_templates(plant_id,item_type,sequence,description,review_status)
    SELECT plant_id,item_type,sequence,description,'PENDING_REVIEW'
    FROM jsonb_to_recordset($1::jsonb) t(plant_id text,item_type text,sequence int,description text)`, [JSON.stringify(data.care)]);
  await db.exec(`INSERT INTO public.growth_stages(stage_id,stage_name,sort_order)
    VALUES ('YOUNG','Young',1),('ACTIVE','Active',2),('FLOWER_HARVEST','Flower or harvest',3),('SLOW_REST','Rest',4);
    INSERT INTO public.plant_photos(plant_id) VALUES ('PLANT-001');`);
  await db.query(`INSERT INTO public.plant_growth_stage_care(plant_id,stage_id,applies)
    SELECT plant_id,stage_id,applies FROM jsonb_to_recordset($1::jsonb) s(plant_id text,stage_id text,applies boolean)`, [JSON.stringify(data.stages)]);

  await assert.rejects(db.exec(prepared.sql), /Explicit production approval/);
  await db.exec("ROLLBACK");
  await assert.rejects(db.exec(release.sql), /Explicit rollout authorization/);
  await db.exec("ROLLBACK");
  await db.query("SELECT set_config('dampka.authorized_release_sha256',$1,false)", [release.releaseId]);
  await assert.rejects(db.exec(release.sql), /bucket is missing or misconfigured/);
  await db.exec("ROLLBACK");
  const bucket = release.bucket;
  await db.query("INSERT INTO storage.buckets VALUES ($1,$1,true,$2,$3)",
    [bucket.id, bucket.file_size_limit, bucket.allowed_mime_types]);
  await assert.rejects(db.exec(release.sql), /bucket is missing or misconfigured/);
  await db.exec("ROLLBACK; UPDATE storage.buckets SET public=false");
  await db.exec("UPDATE public.plant_photos SET is_approved_for_publication=true");
  await assert.rejects(db.exec(release.sql), /placeholders only/);
  await db.exec("ROLLBACK; UPDATE public.plant_photos SET is_approved_for_publication=false");
  const flip = "UPDATE public.plant_growth_stage_care SET applies = NOT applies WHERE plant_id='PLANT-001' AND stage_id='YOUNG'";
  await db.exec(flip);
  await assert.rejects(db.exec(release.sql), /stage applicability differs/);
  await db.exec("ROLLBACK");
  assert.equal(await count("SELECT count(*)::int n FROM public.plants WHERE is_published"), 0);
  assert.equal((await db.query("SELECT to_regclass('public.plant_catalogue_profiles') AS profile_table")).rows[0].profile_table, null);
  assert.equal((await db.query("SELECT to_regclass('public.garden_private_photos') AS photo_table")).rows[0].photo_table, null);
  const templateIds = await db.query("SELECT template_item_id FROM public.plant_care_templates ORDER BY template_item_id");
  await db.exec(flip);
  await db.exec(release.sql);
  assert.deepEqual((await db.query("SELECT template_item_id FROM public.plant_care_templates ORDER BY template_item_id")).rows, templateIds.rows);
  assert.equal(await count("SELECT count(*)::int n FROM public.plant_photos WHERE NOT is_approved_for_publication"), 1);
  await db.exec("RESET dampka.authorized_release_sha256; SET ROLE dampka_catalogue_reader");

  const read = createPlantLibraryReader(async (sql, values) => (await db.query(sql, values)).rows, undefined, { profiles: true });
  const list = { action: "list", query: "", category: null, difficulty: null, limit: 20, offset: 0 };
  const first = await read(list);
  const second = await read({ ...list, offset: 20 });
  assert.equal(first.total_matches, 30);
  assert.equal(first.plants.length, 20);
  assert.equal(second.plants.length, 10);
  assert.deepEqual([...first.plants, ...second.plants].map((p) => p.plant_id).sort(), data.profiles.map((p) => p.plant_id).sort());
  assert.ok([...first.plants, ...second.plants].every((p) => p.image === null));
  for (const plant of data.profiles) {
    const detail = await read({ ...list, limit: 1 }, plant.plant_id);
    assert.deepEqual(detail.profile, plant.profile_content);
    assert.equal(detail.care_items.length, data.care.filter((t) => t.plant_id === plant.plant_id).length);
  }
  await assert.rejects(db.query("SELECT * FROM public.garden_private_photos"), { code: "42501" });
  await db.exec("RESET ROLE; SET ROLE service_role");

  for (const [index, token] of [owner, other].entries()) {
    await db.query("SELECT public.issue_telegram_session($1,'Local test',$2,$3,floor(extract(epoch FROM clock_timestamp()))::bigint)",
      [91000 + index, String(index + 1).repeat(64), await sha256(token)]);
  }
  const rpc = async (name, args) => {
    const keys = Object.keys(args);
    assert.match(name, /^[a-z_]+$/);
    for (const key of keys) assert.match(key, /^p_[a-z_]+$/);
    const parameters = keys.map((key, index) => `${key} => $${index + 1}`).join(", ");
    return (await db.query(`SELECT public.${name}(${parameters}) AS result`, Object.values(args))).rows[0].result;
  };
  const garden = apiHandler({ allowedOrigins: origin }, rpc, { fullGarden: true });
  const create = (plant_id) => garden(request({ action: "gardens.create", plant_id, operation_id: op(1), start_date: "2026-01-01" }, owner));
  assert.equal((await create("A")).status, 404);
  assert.equal((await create("D")).status, 404);
  const created = await create("PLANT-001");
  assert.equal(created.status, 200);
  const { garden_entry_id } = await created.json();
  const care = await (await garden(request({ action: "gardens.care.get", garden_entry_id }, owner))).json();
  assert.equal(care.tasks.length, data.care.filter((t) => t.plant_id === "PLANT-001").length);
  assert.ok(care.tasks.every((task) => !task.reminder_enabled && task.interval_days === null));

  assert.equal(bucket.id, productionPhotoStorage.bucket);
  assert.equal(bucket.public, false);
  assert.deepEqual(bucket.allowed_mime_types, ["image/jpeg", "image/png"]);
  assert.equal(bucket.file_size_limit, 5 * 1024 * 1024);
  const storageObjects = new Map();
  const storage = async (url, options) => {
    const destination = new URL(url);
    assert.equal(destination.origin, productionPhotoStorage.url);
    assert.equal(options.headers.apikey, "sb_secret_local_test");
    if (options.method === "DELETE") {
      for (const path of JSON.parse(options.body).prefixes) storageObjects.delete(path);
    } else {
      const path = destination.pathname.split(`/${bucket.id}/`)[1];
      assert.ok(path);
      if (options.method === "POST") storageObjects.set(path, options.body);
      if (options.method === "GET") return new Response(storageObjects.get(path));
    }
    return new Response(null, { status: 200 });
  };
  const config = { allowedOrigins: origin, supabaseUrl: productionPhotoStorage.url, serviceKey: "sb_secret_local_test" };
  const photos = stagingPhotoHandler(config, rpc, storage, productionPhotoStorage);
  const bytes = (await readFile(new URL("../assets/capstone_ui/leaf.png", import.meta.url))).toString("base64");
  const upload = await photos(request({ action: "upload", garden_entry_id, operation_id: op(2),
    caption: "Local test photo", taken_at: null, mime_type: "image/png", bytes }, owner));
  assert.equal(upload.status, 200);
  const { photo } = await upload.json();
  assert.equal(photo.object_path, undefined);
  const get = (token) => photos(request({ action: "get", garden_entry_id, photo_id: photo.photo_id }, token));
  assert.equal((await get(other)).status, 404);
  assert.equal((await get()).status, 401);
  assert.equal((await (await get(owner)).json()).bytes, bytes);
  assert.equal((await photos(request({ action: "delete", garden_entry_id, photo_id: photo.photo_id, operation_id: op(3) }, owner))).status, 200);
  assert.equal((await get(owner)).status, 404);
  await db.exec("RESET ROLE; UPDATE private.garden_photo_cleanup SET not_before=clock_timestamp()-interval '1 second'; SET ROLE service_role");
  await cleanStagingPhotos(config, rpc, storage, productionPhotoStorage);
  assert.equal(storageObjects.size, 0);
  console.log("PASS: rollout authorization, missing/public bucket denial, atomic schema and catalogue rollback, 30 placeholder catalogue cards, independent care copies, and private photo upload/read/delete/cleanup with anonymous/cross-account denial.");
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
} finally {
  await db.close();
}
