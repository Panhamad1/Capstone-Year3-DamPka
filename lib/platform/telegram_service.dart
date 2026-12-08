import 'telegram_service_stub.dart'
    if (dart.library.js_interop) 'telegram_service_web.dart'
    as platform;

/// Interface shared by web and future Android code.
abstract interface class TelegramService {
  String get initData;
  void ready();
}

TelegramService createTelegramService() => platform.PlatformTelegramService();
