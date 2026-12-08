import 'dart:js_interop';

@JS('globalThis.location.assign')
external void _navigate(String url);

Future<bool> openDamPkaMiniApp() async {
  try {
    _navigate('https://t.me/dampka_bot/DamPka');
    return true;
  } catch (_) {
    return false;
  }
}
