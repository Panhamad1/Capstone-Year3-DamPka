import 'dart:js_interop';

@JS('globalThis.location.assign')
external void _navigate(String url);

@JS('globalThis.dampkaOpenStagingTelegram')
external JSFunction? get _openStagingTelegram;

Future<bool> openDamPkaMiniApp() =>
    _openTelegramUrl('https://t.me/dampka_bot/DamPka');

Future<bool> openStagingDamPkaMiniApp() async {
  const url = 'https://t.me/dampka_bot/DamPkaStaging?startapp=dampka_stage';
  try {
    final openTelegram = _openStagingTelegram;
    if (openTelegram != null) {
      openTelegram.callAsFunction(null, url.toJS);
      return true;
    }
  } catch (_) {
    // Use the public Telegram link if the native handoff fails immediately.
  }
  return _openTelegramUrl(url);
}

Future<bool> _openTelegramUrl(String url) async {
  try {
    _navigate(url);
    return true;
  } catch (_) {
    return false;
  }
}
