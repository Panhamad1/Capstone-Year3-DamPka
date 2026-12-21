// Capture Telegram's original signed launch data before the app can change the URL.
// The staging server verifies this string before creating a session.
const telegramLaunch = new URLSearchParams(globalThis.location.hash.slice(1));
const telegramQuery = new URLSearchParams(globalThis.location.search);
globalThis.dampkaStagingLaunchData = telegramLaunch.get('tgWebAppData') ||
  telegramQuery.get('tgWebAppData') || '';

// Report only which kind of launch reached staging. The signed data stays in
// the auth request and is never included in these diagnostics.
document.addEventListener('DOMContentLoaded', () => {
  const webApp = globalThis.Telegram?.WebApp;
  const telegramContext = telegramLaunch.has('tgWebAppPlatform') ||
    telegramQuery.has('tgWebAppPlatform') ||
    Boolean(webApp?.platform && webApp.platform !== 'unknown');
  const state = globalThis.dampkaStagingLaunchData ? 'url_data' :
    webApp?.initData ? 'sdk_data' :
    telegramContext ? 'telegram_without_data' : 'browser_without_data';
  fetch('/staging-launch-status', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ state }),
    keepalive: true,
  }).catch(() => {});
}, { once: true });

globalThis.dampkaOpenStagingTelegram = (httpsLink) => {
  const webApp = globalThis.Telegram?.WebApp;
  if (webApp?.platform && webApp.platform !== 'unknown' && typeof webApp.openTelegramLink === 'function') {
    webApp.openTelegramLink(httpsLink);
    return;
  }

  if (/Android|iPhone|iPad|iPod/i.test(globalThis.navigator.userAgent)) {
    globalThis.location.assign('tg://resolve?domain=dampka_bot&appname=DamPkaStaging&startapp=dampka_stage');
    return;
  }
  globalThis.location.assign(httpsLink);
};
