import { createPlantLibraryBackend } from "./connection.ts";

// Credentials and the TCP driver stay on the server. No connection opens until
// a validated catalogue read; preflights and rejected requests never connect.
const staging = Deno.args.includes("--staging-local");
const handler = createPlantLibraryBackend(
  (name) => Deno.env.get(name),
  undefined,
  { staging, profiles:staging&&Deno.args.includes('--staging-catalogue') },
);
if (staging) {
  Deno.serve({ hostname: "127.0.0.1" }, handler);
} else {
  Deno.serve(handler);
}
