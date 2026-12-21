import 'dart:js_interop';

@JS('globalThis.open')
external JSObject? _open(String url, String target, String features);
Future<bool> openDamPkaTutorials() async {
  try {
    _open('https://t.me/+aMQBdybcriZjYjU1', '_blank', 'noopener,noreferrer');
    return true;
  } catch (_) {
    return false;
  }
}
