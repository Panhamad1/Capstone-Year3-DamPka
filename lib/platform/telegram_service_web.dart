import 'dart:js_interop';

import 'telegram_service.dart';

@JS('globalThis.Telegram')
external _Telegram? get _telegram;

@JS('globalThis.dampkaStagingLaunchData')
external String? get _stagingLaunchData;

extension type _Telegram._(JSObject _) implements JSObject {
  @JS('WebApp')
  external _TelegramWebApp? get webApp;
}

extension type _TelegramWebApp._(JSObject _) implements JSObject {
  external String? get initData;
  external void ready();
  external void openTelegramLink(String url);
}

bool openLinkInsideTelegram(String url) {
  final webApp = _telegram?.webApp;
  if (webApp == null || (webApp.initData ?? '').isEmpty) return false;
  webApp.openTelegramLink(url);
  return true;
}

class PlatformTelegramService implements TelegramService {
  @override
  String get initData {
    if (const bool.fromEnvironment('CAPSTONE_STAGING')) {
      final launchData = _stagingLaunchData;
      if (launchData != null && launchData.isNotEmpty) return launchData;
    }
    return _telegram?.webApp?.initData ?? '';
  }

  @override
  void ready() => _telegram?.webApp?.ready();
}
