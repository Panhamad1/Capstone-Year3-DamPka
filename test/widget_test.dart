import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/main.dart';
import 'package:smart_plant_companion/data/services/session_service.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/platform/telegram_service.dart';

class _Telegram implements TelegramService {
  @override
  String get initData => 'synthetic-launch';
  @override
  void ready() {}
}

http.Response _accepted() => http.Response(
  jsonEncode({
    'success': true,
    'session_token': List.filled(43, 'a').join(),
    'expires_at': DateTime.now()
        .toUtc()
        .add(const Duration(hours: 1))
        .toIso8601String(),
    'user': {'user_id': '12345678-1234-1234-1234-123456789abc'},
  }),
  200,
);

void main() {
  testWidgets(
    'normal entrypoint opens outside-Telegram screen with no preview controls',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('Please open through Telegram'), findsOneWidget);
      expect(find.textContaining('HARNESS'), findsNothing);
      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'normal entrypoint waits for real service response before session page',
    (tester) async {
      final pending = Completer<http.Response>();
      final service = SessionService(
        api: SessionApi(client: MockClient((_) => pending.future)),
      );
      addTearDown(service.dispose);
      await tester.pumpWidget(MyApp(session: service, telegram: _Telegram()));
      await tester.pump();
      expect(
        find.text('Connecting securely'),
        findsNWidgets(2),
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data)
            .join(' | '),
      );
      expect(find.text('Telegram session active'), findsNothing);
      pending.complete(_accepted());
      await tester.pumpAndSettle();
      expect(find.text('Telegram session active'), findsOneWidget);
      expect(find.textContaining('12345678-'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'public navigation survives late login and Back never logs in again',
    (tester) async {
      final pending = Completer<http.Response>();
      var calls = 0;
      final service = SessionService(
        api: SessionApi(
          client: MockClient((_) {
            calls++;
            return pending.future;
          }),
        ),
      );
      addTearDown(service.dispose);
      await tester.pumpWidget(MyApp(session: service, telegram: _Telegram()));
      await tester.pump();
      await tester.tap(find.text('Browse Plant Library'));
      await tester.pumpAndSettle();
      expect(find.text('Plant Library unavailable'), findsOneWidget);
      pending.complete(_accepted());
      await tester.pumpAndSettle();
      expect(find.text('Plant Library unavailable'), findsOneWidget);
      expect(find.text('Telegram session active'), findsNothing);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Telegram session active'), findsOneWidget);
      expect(calls, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('failed Telegram link reports safe actionable feedback', (
    tester,
  ) async {
    await tester.pumpWidget(MyApp(openTelegram: () async => false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open in Telegram'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Could not open Telegram. Please open @dampka_bot and launch DamPka.',
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'resume hides session page until server recheck and rejects revoked session',
    (tester) async {
      final status = Completer<http.Response>();
      var logins = 0;
      var checks = 0;
      Object? requestedAction;
      final service = SessionService(
        api: SessionApi(
          client: MockClient((request) {
            if (request.url.path.endsWith('telegram-auth')) {
              logins++;
              return Future.value(_accepted());
            }
            checks++;
            requestedAction = jsonDecode(request.body);
            return status.future;
          }),
        ),
      );
      addTearDown(service.dispose);
      await tester.pumpWidget(MyApp(session: service, telegram: _Telegram()));
      await tester.pumpAndSettle();
      expect(find.text('Telegram session active'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.text('Telegram session active'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(checks, 1);
      expect(requestedAction, {'action': 'session.status'});
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Connecting securely'), findsNothing);
      status.complete(http.Response('{"error":"invalid_session"}', 401));
      await tester.pumpAndSettle();
      expect(find.text('Your session has ended'), findsNWidgets(2));
      expect(find.text('Telegram session active'), findsNothing);
      expect(logins, 1);
      expect(checks, 1);
      expect(service.sessionInfo, isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test('web entrypoint loads official Telegram SDK before Flutter', () {
    final html = File('web/index.html').readAsStringSync();
    expect(
      html.indexOf('https://telegram.org/js/telegram-web-app.js?65'),
      greaterThan(0),
    );
    expect(
      html.indexOf('telegram-web-app.js'),
      lessThan(html.indexOf('flutter_bootstrap.js')),
    );
    expect(html, isNot(contains('initDataUnsafe')));
  });
}
