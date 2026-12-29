@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:test/test.dart';
import 'package:smart_plant_companion/platform/telegram_service.dart';
import 'package:smart_plant_companion/platform/tutorial_link.dart';

@JS('globalThis.Telegram')
external set telegram(JSAny? value);

@JS('globalThis.open')
external JSFunction get browserOpen;

@JS('globalThis.open')
external set browserOpen(JSFunction value);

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

  test(
    'tutorial uses the native Telegram link during a Mini App launch',
    () async {
      final opened = <String>[];
      telegram = {
        'WebApp': {
          'initData': 'synthetic-launch-data',
          'openTelegramLink': ((String url) => opened.add(url)).toJS,
        },
      }.jsify();
      final originalOpen = browserOpen;
      addTearDown(() => browserOpen = originalOpen);
      var popupOpened = false;
      browserOpen = ((String url, String target, String features) {
        popupOpened = true;
      }).toJS;

      expect(await openDamPkaTutorials(), isTrue);
      expect(opened, ['https://t.me/+aMQBdybcriZjYjU1']);
      expect(popupOpened, isFalse);
    },
  );

  test(
    'tutorial falls back to a browser link outside Telegram or on SDK error',
    () async {
      final opened = <List<String>>[];
      final originalOpen = browserOpen;
      addTearDown(() => browserOpen = originalOpen);
      browserOpen = ((String url, String target, String features) {
        opened.add([url, target, features]);
      }).toJS;
      telegram = null;
      expect(await openDamPkaTutorials(), isTrue);

      void unavailableLink(String _) {
        throw StateError('Unavailable on this client');
      }

      telegram = {
        'WebApp': {
          'initData': 'synthetic-launch-data',
          'openTelegramLink': unavailableLink.toJS,
        },
      }.jsify();
      expect(await openDamPkaTutorials(), isTrue);
      expect(opened, [
        ['https://t.me/+aMQBdybcriZjYjU1', '_blank', 'noopener,noreferrer'],
        ['https://t.me/+aMQBdybcriZjYjU1', '_blank', 'noopener,noreferrer'],
      ]);
    },
  );
}
