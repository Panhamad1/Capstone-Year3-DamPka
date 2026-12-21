import assert from "node:assert/strict";
import { readFile, readdir } from "node:fs/promises";
import { test } from "node:test";

test("Netlify production package serves the static Supabase client", async () => {
  const artifact = new URL("../build/netlify-production-supabase/", import.meta.url);
  const [files, webFiles, html, toml, bundle] = await Promise.all([
    readdir(artifact),
    readdir(new URL("web/", artifact)),
    readFile(new URL("web/index.html", artifact), "utf8"),
    readFile(new URL("netlify.toml", artifact), "utf8"),
    readFile(new URL("web/main.dart.js", artifact), "utf8"),
  ]);
  assert.deepEqual(files.filter((name) => name !== ".netlify").sort(), ["netlify.toml", "web"]);
  assert.ok(!webFiles.some((name) => name === ".netlify" || name.startsWith(".env")));
  assert.match(toml, /publish = "web"/);
  assert.ok(!toml.includes("[functions"));
  assert.ok(!html.includes("telegram-launch.js"));
  assert.ok(bundle.includes("https://kugffyrzcegwykinenjs.supabase.co/functions/v1/capstone/"));
  for (const value of ["telegram-auth", "plant-library", "dampka-api", "garden-photos"]) {
    assert.ok(bundle.includes(value), "Missing client route " + value);
  }
  assert.doesNotMatch(bundle, /DamPkaStaging|PLANT_LIBRARY_DATABASE_URL|DAMPKA_PHOTO_CLEANUP_TOKEN|SUPABASE_SERVICE_ROLE_KEY/);
});
