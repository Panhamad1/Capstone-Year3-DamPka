import 'dart:js_interop';

@JS('globalThis.open')
external JSObject? _open(String url, String target, String features);
Future<bool> openPlantSource(String url) async {
  try {
    _open(url, '_blank', 'noopener,noreferrer');
    return true;
  } catch (_) {
    return false;
  }
}
