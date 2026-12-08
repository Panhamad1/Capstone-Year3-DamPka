@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:test/test.dart';
import 'package:smart_plant_companion/platform/telegram_service.dart';

@JS('globalThis.Telegram')
external set telegram(JSAny? value);

void main() {
  tearDown(() => telegram = null);

  test('web adapter handles absent SDK', () {
    telegram = null;
    final adapter = createTelegramService();
    expect(adapter.initData, isEmpty);
    expect(adapter.ready, returnsNormally);
  });

  test('web adapter reads raw launch data and invokes SDK ready', () {
    var readyCalled = false;
    telegram = {
      'WebApp': {
        'initData': 'synthetic-launch-data',
        'ready': (() {
          readyCalled = true;
        }).toJS,
      },
    }.jsify();
    final adapter = createTelegramService();
    expect(adapter.initData, 'synthetic-launch-data');
    adapter.ready();
    expect(readyCalled, isTrue);
  });
}
