import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { test } from "node:test";
import { PGlite } from "../../build/catalogue-sql-test/node_modules/@electric-sql/pglite/dist/index.js";
import { productionMigration, photoLimitUpgrade } from "../../tool/prepare-production-migration.mjs";
import { sha256 } from "../functions/_shared/crypto.ts";
import { productionPhotoStorage } from "../functions/dampka-api/staging_photos.ts";
import { createPlantLibraryBackend } from "../functions/plant-library/connection.ts";
import { authHandler } from "../functions/telegram-auth/handler.ts";
import { createCapstoneHandler } from "../functions/capstone/handler.ts";
import { publicCatalogueBucket, resolveCataloguePhoto } from "../functions/capstone/catalogue_photos.ts";

const origin = "https://dampka.netlify.app";
const pagesOrigin = "https://panhamad1.github.io";

test("production API allows both app hosts and rejects unrelated origins", async () => {
  const env = { SUPABASE_URL: productionPhotoStorage.url, SUPABASE_SERVICE_ROLE_KEY: "sb_secret_synthetic" };
  const handle = createCapstoneHandler((name) => env[name]);
  for (const route of ["plant-library", "telegram-auth", "dampka-api", "garden-photos"]) {
    for (const host of [origin, pagesOrigin, "https://other.github.io", "https://dampka-staging.netlify.app"]) {
      const allowed = host === origin || host === pagesOrigin;
      const res = await handle(new Request(`${productionPhotoStorage.url}/functions/v1/capstone/${route}`, {
        method: "OPTIONS", headers: { Origin: host, "Access-Control-Request-Headers": "authorization,content-type" },
      }));
      assert.equal(res.status, allowed ? 204 : 403, `${route} ${host}`);
      assert.equal(res.headers.get("access-control-allow-origin"), allowed ? host : null);
    }
  }
});
const owner = "a".repeat(43);
const other = "b".repeat(43);
const operation = "a0000000-0000-4000-8000-000000000001";
const send = (body, token, host = origin) => new Request(`${host}/test`, {
  method: "POST",
  headers: { Origin: host, "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}) },
  body: JSON.stringify(body),
});

test("catalogue image resolver serves only reachable approved-bucket raster objects", async () => {
  let requests = 0;
  const resolve = resolveCataloguePhoto(async (url, options) => {
    requests++;
    assert.equal(options.method, "HEAD");
    assert.equal(options.redirect, "error");
    assert.equal(new URL(url).origin, productionPhotoStorage.url);
    if (url.endsWith("missing.png")) return new Response(null, { status: 404 });
    if (url.endsWith("invalid.png")) return new Response(null, { headers: { "Content-Type": "text/html" } });
    return new Response(null, { headers: { "Content-Type": "image/png" } });
  });
  for (const [bucket, path] of [[productionPhotoStorage.bucket, "PLANT-001/photo.png"],
    [publicCatalogueBucket, "../secret.png"], [publicCatalogueBucket, "PLANT-001/photo.svg"]]) {
    assert.equal(await resolve({ bucket, path }), null);
  }
  assert.equal(requests, 0);
  assert.match(await resolve({ bucket: publicCatalogueBucket, path: "PLANT-001/photo.png" }), /\/dampka-catalogue-images\/PLANT-001\/photo\.png$/);
  assert.equal(await resolve({ bucket: publicCatalogueBucket, path: "missing.png" }), null);
  assert.equal(await resolve({ bucket: publicCatalogueBucket, path: "invalid.png" }), null);
});

test("production SQL preserves sessions and legacy photos, excludes fixtures and isolates gardens and Storage", async (t) => {
  const db = new PGlite();
  t.after(() => db.close());
  await db.exec("CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role BYPASSRLS");
  for (const path of [
    "drafts/catalogue_staging_fixture.sql", "drafts/catalogue_reader.sql", "drafts/catalogue_details_staging.sql",
    "drafts/garden_ownership_staging.sql", "migrations/20261128202412_telegram_session_security.sql",
  ]) {
    await db.exec(await readFile(new URL(`../${path}`, import.meta.url), "utf8"));
  }
  await db.exec(`DROP OWNED BY dampka_catalogue_reader; DROP ROLE dampka_catalogue_reader;
    ALTER TABLE public.plant_care_templates ADD COLUMN research_status text NOT NULL DEFAULT 'PENDING_REVIEW';
    ALTER TABLE public.plant_growth_stage_care ADD COLUMN research_status text NOT NULL DEFAULT 'PENDING_REVIEW';
    CREATE TABLE public.care_logs (
      care_log_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      garden_entry_id uuid NOT NULL REFERENCES public.garden_entries ON DELETE CASCADE,
      garden_task_id uuid,
      FOREIGN KEY (garden_entry_id,garden_task_id) REFERENCES public.garden_tasks(garden_entry_id,garden_task_id)
        ON UPDATE CASCADE ON DELETE SET NULL (garden_task_id)
    );
    CREATE SCHEMA storage;
    CREATE TABLE storage.objects(bucket_id text, name text);
    ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;
    GRANT USAGE ON SCHEMA storage TO anon,authenticated;
    GRANT ALL ON storage.objects TO anon,authenticated;
    CREATE POLICY unrelated_public_access ON storage.objects FOR ALL TO anon,authenticated USING (true) WITH CHECK (true);
    INSERT INTO storage.objects VALUES ('dampka-private-garden','private'),('other-bucket','public');
    INSERT INTO public.garden_photos VALUES ('existing-photo');`);
  const migration = await productionMigration();
  await assert.rejects(db.exec(migration), /Synthetic catalogue entries are present/);
  await db.exec(`ROLLBACK;
    DELETE FROM public.plant_photos; DELETE FROM public.plants;
    INSERT INTO public.plants(plant_id,common_name,scientific_name,is_published,research_status)
    VALUES ('PLANT-001','Local test plant','Synthetic fixture',true,'VERIFIED');
    INSERT INTO public.plant_care_templates(plant_id,item_type,sequence,description,review_status,is_active,research_status)
    VALUES ('PLANT-001','Start step',1,'Local mock step','VERIFIED',true,'VERIFIED'),
           ('PLANT-001','Start step',2,'Pending template','VERIFIED',true,'PENDING_REVIEW');`);
  await db.exec("SET ROLE service_role");
  for (const [index, token] of [owner, other].entries()) {
    await db.query("SELECT public.issue_telegram_session($1,'Synthetic',$2,$3,floor(extract(epoch FROM clock_timestamp()))::bigint)",
      [90001 + index, String(index + 1).repeat(64), await sha256(token)]);
  }
  await db.exec("RESET ROLE");
  await db.exec(migration);
  assert.deepEqual((await db.query("SELECT id FROM public.garden_photos")).rows, [{ id: "existing-photo" }]);
  await assert.rejects(db.exec("INSERT INTO public.plants(plant_id) VALUES ('D')"), { code: "23514" });
  for (const role of ["anon", "authenticated"]) {
    await db.exec(`SET ROLE ${role}`);
    assert.deepEqual((await db.query("SELECT name FROM storage.objects")).rows, [{ name: "public" }]);
    await assert.rejects(db.exec("INSERT INTO storage.objects VALUES ('dampka-private-garden','blocked')"), { code: "42501" });
    await assert.rejects(db.query("SELECT * FROM public.garden_private_photos"), { code: "42501" });
    await db.exec("RESET ROLE");
  }
  await db.exec("SET ROLE dampka_catalogue_reader");
  assert.deepEqual((await db.query("SELECT plant_id FROM public.plants")).rows, [{ plant_id: "PLANT-001" }]);
  await assert.rejects(db.query("SELECT * FROM public.garden_entries"), { code: "42501" });
  await db.exec("RESET ROLE; SET ROLE service_role");

  const rpc = async (name, args) => {
    assert.match(name, /^[a-z_]+$/);
    const keys = Object.keys(args);
    for (const key of keys) assert.match(key, /^p_[a-z_]+$/);
    const params = keys.map((key, index) => `${key} => $${index + 1}`).join(",");
    return (await db.query(`SELECT public.${name}(${params}) AS result`, Object.values(args))).rows[0].result;
  };
  const env = { SUPABASE_URL: productionPhotoStorage.url, SUPABASE_SERVICE_ROLE_KEY: "sb_secret_synthetic",
    DAMPKA_PHOTO_CLEANUP_TOKEN: "k".repeat(43) };
  const handle = createCapstoneHandler((name) => env[name], { rpcFor: () => rpc, storageFetch: storage });
  const route = (name, request) => handle(new Request(`${productionPhotoStorage.url}/functions/v1/capstone/${name}`, request));
  const garden = (request) => route("dampka-api", request);
  const create = (plant_id) => garden(send({ action: "gardens.create", plant_id, operation_id: operation, start_date: "2026-01-01" }, owner));
  assert.equal((await create("A")).status, 404);
  assert.equal((await create("D")).status, 404);
  const created = await create("PLANT-001");
  assert.equal(created.status, 200);
  const { garden_entry_id } = await created.json();
  const care = (token) => garden(send({ action: "gardens.care.get", garden_entry_id }, token));
  assert.equal((await care(other)).status, 404);
  assert.equal((await care()).status, 401);
  const workspace = await (await care(owner)).json();
  assert.equal(workspace.tasks.length, 1);
  assert.equal(workspace.tasks[0].description, "Local mock step");
  assert.equal(workspace.tasks[0].reminder_enabled, false);

  const store = new Map();
  async function storage(url, options) {
    assert.equal(new URL(url).origin, productionPhotoStorage.url);
    assert.equal(options.headers.apikey, "sb_secret_synthetic");
    const object = new URL(url).pathname.split(`/${productionPhotoStorage.bucket}/`)[1];
    if (options.method === "POST") store.set(object, options.body);
    if (options.method === "GET") return new Response(store.get(object));
    return new Response(null, { status: 200 });
  }
  const photos = (request) => route("garden-photos", request);
  assert.equal((await photos(new Request(origin, { method: "OPTIONS", headers: { Origin: origin,
    "Access-Control-Request-Headers": "authorization,content-type" } }))).status, 204);
  assert.equal((await photos(send({}, undefined, "https://dampka-staging.netlify.app"))).status, 403);
  assert.equal((await route("photo-cleanup", send({}))).status, 401);
  assert.equal((await route("photo-cleanup", new Request(origin, { method: "POST",
    headers: { "x-dampka-cleanup-token": env.DAMPKA_PHOTO_CLEANUP_TOKEN } }))).status, 204);
  const bytes = (await readFile(new URL("../../assets/capstone_ui/leaf.png", import.meta.url))).toString("base64");
  const upload = await photos(send({ action: "upload", garden_entry_id, operation_id: operation,
    caption: "Local image", taken_at: null, mime_type: "image/png", bytes }, owner));
  assert.equal(upload.status, 200);
  const { photo } = await upload.json();
  assert.equal(photo.object_path, undefined);
  const get = (token) => photos(send({ action: "get", garden_entry_id, photo_id: photo.photo_id }, token));
  assert.equal((await get(other)).status, 404);
  assert.equal((await get()).status, 401);
  // Rehearse the additive upgrade on a populated journal. Sign in from
  // a separate session and retrieve the exact saved bytes without re-upload.
  await db.exec("RESET ROLE");
  await db.exec(await photoLimitUpgrade());
  await db.exec("SET ROLE service_role");
  const laptop = "l".repeat(43);
  await db.query("SELECT public.issue_telegram_session($1,'Synthetic',$2,$3,floor(extract(epoch FROM clock_timestamp()))::bigint)",
    [90001, "8".repeat(64), await sha256(laptop)]);
  const list = await photos(send({ action: "list", garden_entry_id, offset: 0 }, laptop));
  const journal = await list.json();
  assert.equal(journal.photos[0].photo_id, photo.photo_id);
  assert.deepEqual(journal.usage,{entry_count:1,account_count:1,bytes:Buffer.from(bytes,"base64").length});
  assert.equal((await (await get(laptop)).json()).bytes, bytes);
  assert.equal((await get(other)).status,404);
  assert.equal((await (await get(owner)).json()).bytes, bytes);
});

test("production rejects privileged catalogue credentials and verified staging launches", async () => {
  const library = createPlantLibraryBackend((name) => ({ APP_ALLOWED_ORIGINS: origin,
    PLANT_LIBRARY_DATABASE_URL: "postgres://postgres:synthetic@db.kugffyrzcegwykinenjs.supabase.co/postgres" })[name],
  async () => assert.fail("privileged connection is forbidden"), { production: true, profiles: true });
  assert.equal((await library(send({ action: "list", query: "", category: null, difficulty: null, limit: 20, offset: 0 }))).status, 503);
  const auth = authHandler({ allowedOrigins: origin, supabaseUrl: productionPhotoStorage.url, serviceKey: "synthetic" },
    async () => assert.fail("staging launch cannot issue a production session"), undefined, undefined,
    async () => ({ telegramUserId: "123", displayName: "Synthetic", launchHash: "a".repeat(64), authDate: 1 }), "dampka_stage");
  assert.equal((await auth(send({ initData: "start_param=dampka_stage" }))).status, 401);
});
