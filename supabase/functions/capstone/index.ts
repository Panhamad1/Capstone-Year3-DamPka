import { createCapstoneHandler } from "./handler.ts";

Deno.serve(createCapstoneHandler((name) => Deno.env.get(name)));
