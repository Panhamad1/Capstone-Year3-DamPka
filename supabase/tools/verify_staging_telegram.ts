import { sha256 } from "../functions/_shared/crypto.ts";
import { HttpError } from "../functions/_shared/http.ts";
import { parseTelegramLaunch, telegramIdentity } from "../functions/_shared/telegram.ts";

// Public verification key for regular Telegram accounts, including our staging app.
// https://core.telegram.org/bots/webapps#validating-data-for-third-party-use
const telegramPublicKey = "e7bf03a2fa4602af4580703d88dda5bb59f32ed8b02a56c187fe7d34caed242d";
const stagingStartParam = "dampka_stage";
const validId = /^[1-9][0-9]{0,15}$/;

export async function createStagingTelegramVerifier(
  botId: string,
  testerIds: readonly string[],
  publicKey?: CryptoKey,
) {
  if (!validId.test(botId) || !testerIds.length || testerIds.some((id) => !validId.test(id))) {
    throw new Error("Set the numeric staging bot ID and at least one numeric tester ID.");
  }
  const allowedUsers = new Set(testerIds);
  const key = publicKey ?? await crypto.subtle.importKey(
    "raw",
    Uint8Array.from(telegramPublicKey.match(/../g)!, (byte) => Number.parseInt(byte, 16)),
    "Ed25519",
    false,
    ["verify"],
  );
  return async (initData: unknown, nowSeconds: number) => {
    const { entries, params, authDate } = parseTelegramLaunch(initData, nowSeconds);
    const signature = params.get("signature") ?? "";
    if (!/^[A-Za-z0-9_-]{86}(?:==)?$/.test(signature) ||
        entries.some(([name, value]) => !/^[a-z][a-z0-9_]*$/.test(name) || /[\r\n]/.test(value))) {
      throw new HttpError(401, "telegram_signature_invalid");
    }
    const fields = entries.filter(([name]) => name !== "hash" && name !== "signature")
      .sort(([a], [b]) => a < b ? -1 : a > b ? 1 : 0)
      .map(([name, value]) => `${name}=${value}`);
    const message = `${botId}:WebAppData\n${fields.join("\n")}`;
    const base64 = signature.slice(0, 86).replaceAll("-", "+").replaceAll("_", "/") + "==";
    const verified = await crypto.subtle.verify(
      "Ed25519", key, Uint8Array.from(atob(base64), (byte) => byte.charCodeAt(0)),
      new TextEncoder().encode(message),
    );
    if (!verified || params.get("start_param") !== stagingStartParam) {
      throw new HttpError(401, "telegram_signature_invalid");
    }
    const identity = telegramIdentity(params, authDate, await sha256(message));
    if (!allowedUsers.has(identity.telegramUserId)) {
      throw new HttpError(403, "staging_tester_required");
    }
    return identity;
  };
}
