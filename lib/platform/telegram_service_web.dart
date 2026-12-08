import 'dart:js_interop';

import 'telegram_service.dart';

@JS('globalThis.Telegram')
external _Telegram? get _telegram;

extension type _Telegram._(JSObject _) implements JSObject {
  @JS('WebApp')
  external _TelegramWebApp? get webApp;
}

extension type _TelegramWebApp._(JSObject _) implements JSObject {
  external String? get initData;
  external void ready();
}

class PlatformTelegramService implements TelegramService {
  @override
  String get initData => _telegram?.webApp?.initData ?? '';

  @override
  void ready() => _telegram?.webApp?.ready();
}
