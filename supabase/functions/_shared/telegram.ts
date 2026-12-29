import { hex, hmac } from "./crypto.ts";
import { HttpError } from "./http.ts";

export function parseTelegramLaunch(initData: unknown, nowSeconds: number) {
  if (typeof initData !== "string" || initData.length === 0 || initData.length > 10000) {
    throw new HttpError(400, "invalid_request");
  }
  const entries = [...new URLSearchParams(initData).entries()];
  if (new Set(entries.map(([key]) => key)).size !== entries.length) {
    throw new HttpError(401, "duplicate_fields");
  }
  const params = new Map(entries);
  const receivedHash = params.get("hash") ?? "";
  const dateString = params.get("auth_date") ?? "";
  const authDate = Number(dateString);
  if (!/^[a-f0-9]{64}$/i.test(receivedHash) || !/^\d+$/.test(dateString) ||
      !Number.isSafeInteger(authDate) || authDate <= 0 ||
      authDate > nowSeconds + 30 || nowSeconds - authDate > 300) {
    throw new HttpError(401, "invalid_or_expired_telegram_data");
  }
  return { entries, params, authDate, receivedHash };
}

export function telegramIdentity(
  params: ReadonlyMap<string, string>,
  authDate: number,
  launchHash: string,
) {
  let user;
  try {
    user = JSON.parse(params.get("user") ?? "null");
  } catch {
    throw new HttpError(401, "invalid_telegram_user");
  }
  if (!user || !Number.isSafeInteger(user.id) || user.id <= 0) {
    throw new HttpError(401, "invalid_telegram_user");
  }
  const displayName = [user.first_name, user.last_name]
    .filter((name) => typeof name === "string").join(" ").trim().slice(0, 160);
  return {
    telegramUserId: String(user.id),
    displayName: displayName || null,
    launchHash,
    authDate,
  };
}

export async function verifyTelegram(initData: unknown, botToken: string, nowSeconds: number) {
  const { entries, params, authDate, receivedHash } = parseTelegramLaunch(initData, nowSeconds);
  const dataCheckString = entries.filter(([key]) => key !== "hash")
    .sort(([a], [b]) => a < b ? -1 : a > b ? 1 : 0)
    .map(([key, value]) => `${key}=${value}`).join("\n");
  const secret = await hmac(new TextEncoder().encode("WebAppData"), botToken);
  const expected = hex(await hmac(new Uint8Array(secret), dataCheckString));
  let difference = 0;
  const provided = receivedHash.toLowerCase();
  for (let index = 0; index < expected.length; index++) {
    difference |= expected.charCodeAt(index) ^ provided.charCodeAt(index);
  }
  if (difference !== 0) throw new HttpError(401, "telegram_signature_invalid");

  // Fingerprint the verified HMAC, not the reorderable raw query string.
  return telegramIdentity(params, authDate, expected);
}
