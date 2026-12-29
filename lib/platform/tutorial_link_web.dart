import 'dart:js_interop';

import 'telegram_service_web.dart';

@JS('globalThis.open')
external JSObject? _open(String url, String target, String features);

Future<bool> openDamPkaTutorials() async {
  const url = 'https://t.me/+aMQBdybcriZjYjU1';
  try {
    if (openLinkInsideTelegram(url)) return true;
  } catch (_) {
    // Older clients can still follow the public invite link.
  }
  try {
    _open(url, '_blank', 'noopener,noreferrer');
    return true;
  } catch (_) {
    return false;
  }
}
