import type postgres from "npm:postgres@3.4.8";
import { HttpError } from "../_shared/http.ts";
import { plantLibraryHandler } from "./handler.ts";
import {
  catalogueDetailSelect, catalogueProductionDetailSelect, catalogueProductionSelect,
  catalogueProfileDetailSelect, catalogueSelect, createPlantLibraryReader,
} from "./reader.ts";
import { SUPABASE_ROOT_CA } from "./supabase_root_ca.ts";
import type { ReferencePhotoResolver } from "./reader.ts";

type Driver = typeof postgres;
type LoadDriver = () => Promise<Driver>;
const project = "kugffyrzcegwykinenjs";
const stagingPooler = "aws-1-ap-southeast-2.pooler.supabase.com";
const stagingUsername = "dampka_catalogue_reader.ekdijwnjkgvyruvsneqz";

function databaseUrl(
  get: (name: string) => string | undefined,
  staging: boolean,
  restricted: boolean,
): string {
  const value = get(
    staging ? "STAGING_READER_DATABASE_URL" : "PLANT_LIBRARY_DATABASE_URL",
  ) ?? "";
  try {
    const url = new URL(value);
    const direct = url.hostname === `db.${project}.supabase.co`;
    const pooler = /^[a-z0-9-]+\.pooler\.supabase\.com$/.test(url.hostname) &&
      decodeURIComponent(url.username).endsWith(`.${project}`);
    const matchesTarget = staging
      ? url.hostname === stagingPooler && url.port === "6543" &&
        url.username === stagingUsername
      : (direct || pooler) && (!restricted || decodeURIComponent(url.username) ===
        (direct ? 'dampka_catalogue_reader' : `dampka_catalogue_reader.${project}`));
    if (
      !["postgres:", "postgresql:"].includes(url.protocol) ||
      !matchesTarget || !url.username || !url.password ||
      url.pathname !== "/postgres" || url.search || url.hash ||
      (url.port && !["5432", "6543"].includes(url.port)) || /\s/.test(value)
    ) {
      throw new Error("invalid_configuration");
    }
    return value;
  } catch {
    throw new HttpError(503, "server_configuration_error");
  }
}

/** One lazy pool per handler, never a client-supplied connection or SQL string. */
export function createPlantLibraryBackend(
  get: (name: string) => string | undefined,
  loadDriver: LoadDriver = async () =>
    (await import("npm:postgres@3.4.8")).default,
  { staging = false, profiles = false, production = false, resolvePhoto }: {
    staging?: boolean; profiles?: boolean; production?: boolean; resolvePhoto?: ReferencePhotoResolver;
  } = {},
) {
  const fullCatalogue = staging || production;
  const productionPhotos = profiles && (production || (staging && resolvePhoto !== undefined));
  const listStatement = productionPhotos ? catalogueProductionSelect : catalogueSelect;
  let pending: Promise<ReturnType<Driver>> | undefined;
  const read = createPlantLibraryReader(async (statement, parameters) => {
    const profileDetail = statement === catalogueProfileDetailSelect || statement === catalogueProductionDetailSelect;
    if (statement !== listStatement && !(fullCatalogue && (
      productionPhotos ? statement === catalogueProductionDetailSelect
        : statement === catalogueDetailSelect || (profiles && statement === catalogueProfileDetailSelect)
    ))) {
      throw new Error("unsupported_statement");
    }
    const url = databaseUrl(get, staging, production);
    pending ??= loadDriver().then((connect) =>
      connect(url, {
        max: 1,
        prepare: false,
        ssl: { ca: SUPABASE_ROOT_CA, rejectUnauthorized: true },
        connect_timeout: 5,
        idle_timeout: 20,
        max_lifetime: 60,
        debug: false,
        onnotice: () => {},
      })
    ).catch((error) => {
      pending = undefined;
      throw error;
    });
    const client = await pending;
    return client.begin("read only", async (transaction) => {
      // Transaction-local deadline; no persistent database setting is changed.
      await transaction.unsafe("SET LOCAL statement_timeout = '5s'");
      if (fullCatalogue) {
        const [identity] = await transaction.unsafe(`SELECT
          session_user = 'dampka_catalogue_reader'
          AND current_user = 'dampka_catalogue_reader'
          AND current_setting('transaction_read_only') = 'on'
          AND row_security_active('public.plants')
          AND row_security_active('public.plant_photos')
          ${statement !== listStatement ? `
          AND row_security_active('public.plant_care_templates')
          AND row_security_active('public.plant_growth_stage_care')
          AND row_security_active('public.growth_stages')` : ""}
          ${profileDetail ? "AND row_security_active('public.plant_catalogue_profiles')" : ""} AS allowed`);
        if (identity?.allowed !== true) {
          throw new Error("unexpected_catalogue_role");
        }
      }
      // The statement is fixed above; all request values remain bound data.
      return transaction.unsafe(
        statement,
        parameters as (string | number | null)[],
      );
    });
  }, resolvePhoto, {profiles: fullCatalogue && profiles, productionPhotos});
  return plantLibraryHandler({
    allowedOrigins: get("APP_ALLOWED_ORIGINS") ?? "",
    localOrigin: staging ? "http://127.0.0.1:7357" : undefined,
    enableDetails: fullCatalogue,
  }, read);
}
