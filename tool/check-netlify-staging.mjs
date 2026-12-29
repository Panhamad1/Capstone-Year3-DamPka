import assert from "node:assert/strict";
import { access, readFile } from "node:fs/promises";
import { test } from "node:test";

const staging = "https://dampka-staging-example.netlify.app";
const hostedStaging = "https://dampka-staging.netlify.app";
const stagingSiteId = "0c8d1bb5-a851-46a4-a879-46b16ec5910d";
const live = "https://dampka.netlify.app";
const artifact = new URL("../build/netlify-staging/", import.meta.url);
const moduleAt = (file) => import(new URL(file, artifact));

test("staging package wires API and photo paths and keeps the live site out", async () => {
  await access(new URL("web/index.html", artifact));
  const toml = await readFile(new URL("netlify.toml", artifact), "utf8");
  assert.match(toml, /\[functions\."photo-cleanup"\]/);
  assert.match(toml, /publish = "web"/);

  Object.assign(process.env, {
    URL: live,
    STAGING_TELEGRAM_ORIGIN: live,
    STAGING_SERVICE_ROLE_KEY: "synthetic-only",
    STAGING_TELEGRAM_BOT_ID: "123456",
    STAGING_TELEGRAM_TEST_USER_IDS: "654321",
  });
  const api = await moduleAt("netlify/functions/staging-api.mts");
  const photo = await moduleAt("netlify/edge-functions/garden-photos.ts");
  const cleanup = await moduleAt("netlify/functions/photo-cleanup.mts");
  globalThis.Netlify = { env: { get: (key) => process.env[key] } };
  globalThis.fetch = async () => assert.fail("Rejected requests must not reach Supabase or Storage");
  const request = (origin, path, body, requestOrigin = origin) => new Request(origin + path, {
    method: "POST",
    headers: { Origin: requestOrigin, "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
  assert.deepEqual(api.config.path, ["/telegram-auth", "/plant-library", "/dampka-api", "/staging-launch-status"]);
  assert.equal(photo.config.path, "/garden-photos");
  assert.equal((await api.default(request(live, "/dampka-api", {}))).status, 503);
  assert.equal((await photo.default(request(live, "/garden-photos", {}), { site: { id: "live" } })).status, 503);
  assert.equal((await cleanup.default()).status, 503);

  Object.assign(process.env, { URL: staging, STAGING_TELEGRAM_ORIGIN: staging });
  delete process.env.STAGING_TELEGRAM_TEST_USER_IDS;
  assert.equal((await api.default(request(staging, "/telegram-auth", { initData: "fake" }))).status, 503);
  assert.equal((await api.default(request(staging, "/plant-library", {}, live))).status, 403);
  process.env.STAGING_TELEGRAM_TEST_USER_IDS = "654321";
  assert.equal((await api.default(request(live, "/dampka-api", {}))).status, 403);
  assert.equal((await api.default(request(staging, "/dampka-api", {}))).status, 401);
  assert.equal((await photo.default(request(staging, "/garden-photos", {}), { site: { id: "live" } })).status, 503);
  process.env.STAGING_TELEGRAM_ORIGIN = hostedStaging;
  assert.equal((await photo.default(request(hostedStaging, "/garden-photos", {}), { site: { id: stagingSiteId } })).status, 401);
  assert.equal((await photo.default(request(live, "/garden-photos", {}), { site: { id: stagingSiteId } })).status, 403);
  process.env.STAGING_TELEGRAM_ORIGIN = staging;
  assert.equal((await api.default(request(staging, "/telegram-auth", { initData: "fake" }))).status, 401);
  assert.equal((await api.default(request(staging, "/plant-library", {}, live))).status, 403);
  const launchStatus = "/staging-launch-status";
  assert.equal((await api.default(request(staging, launchStatus, { state: "url_data" }))).status, 204);
  assert.equal((await api.default(request(staging, launchStatus, { state: "custom" }))).status, 400);
  assert.equal((await api.default(request(staging, launchStatus, { state: "url_data", initData: "extra" }))).status, 400);
  assert.equal((await api.default(request(staging, launchStatus, { state: "url_data" }, live))).status, 403);
});
