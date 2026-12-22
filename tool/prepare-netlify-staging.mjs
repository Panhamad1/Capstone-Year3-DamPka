import { cp, mkdir, readdir, readFile, writeFile } from "node:fs/promises";

const repo = new URL("../", import.meta.url);
const production = process.argv[2] === "--production-candidate";
const channel = production ? "production" : "staging";
const template = new URL(`tool/netlify-${channel}/`, repo);
const destination = new URL(production ? "build/netlify-production-supabase/" : "build/netlify-staging/", repo);
const web = new URL(`build/capstone-${channel}-web/`, repo);
const bundle = await readFile(new URL("main.dart.js", web), "utf8");
const hasStagingLink = bundle.includes("DamPkaStaging?startapp=dampka_stage");
if (!bundle.includes("gardens.care.get") || (production ? hasStagingLink : !hasStagingLink)) {
  throw new Error(`Build the full ${channel} entry point with its documented flags first.`);
}
if (production && !bundle.includes("https://kugffyrzcegwykinenjs.supabase.co/functions/v1/capstone/")) {
  throw new Error("The production web bundle must use the hosted Supabase Capstone path.");
}

await mkdir(destination, { recursive: true });
for (const name of production ? ["netlify.toml"] : ["netlify.toml", "netlify"]) {
  await cp(new URL(name, template), new URL(name, destination), { recursive: true });
}
await cp(web, new URL("web/", destination), { recursive: true });
const stagingIndex = new URL("web/index.html", destination);
const indexHtml = await readFile(stagingIndex, "utf8");
if (!indexHtml.includes("<head>")) throw new Error("Staging index is missing its head element.");
if (!production) {
  await writeFile(stagingIndex, indexHtml.replace("<head>",
    '<head>\n  <script src="telegram-launch.js"></script>'));
  await cp(new URL("telegram-launch.js", template), new URL("web/telegram-launch.js", destination));
}
const licenses = new URL("web/font-licenses/", destination);
await mkdir(licenses, { recursive: true });
for (const name of ["Inter-OFL.txt", "KantumruyPro-OFL.txt"]) {
  await cp(new URL("assets/fonts/" + name, repo), new URL(name, licenses));
}
if (production) {
  console.log("Prepared static build/netlify-production-supabase. No site was linked or deployed.");
  process.exit(0);
}
for (const name of ["package.json", "package-lock.json"]) {
  await cp(new URL(name, template), new URL(name, destination));
}
for (const directory of ["_shared", "dampka-api", "plant-library", "telegram-auth"]) {
  const path = "supabase/functions/" + directory + "/";
  const target = new URL(path, destination);
  await mkdir(target, { recursive: true });
  for (const file of await readdir(new URL(path, repo))) {
    if (!file.endsWith(".ts") || file === "index.ts") continue;
    await cp(new URL(path + file, repo), new URL(file, target));
  }
}
const verifier = "supabase/tools/verify_staging_telegram.ts";
const photoResolver = "supabase/functions/capstone/catalogue_photos.ts";
await cp(new URL(photoResolver, repo), new URL(photoResolver, destination));
await mkdir(new URL("supabase/tools/", destination), { recursive: true });
await cp(new URL(verifier, repo), new URL(verifier, destination));

// The isolated Netlify package uses the same pinned driver through Node's npm resolver.
const connection = new URL("supabase/functions/plant-library/connection.ts", destination);
const source = await readFile(connection, "utf8");
if (!source.includes("npm:postgres@3.4.8")) {
  throw new Error("Check the Netlify package's PostgreSQL driver version.");
}
await writeFile(connection, source.replaceAll("npm:postgres@3.4.8", "postgres"));
console.log(`Prepared build/netlify-${channel}. No site was linked or deployed.`);
