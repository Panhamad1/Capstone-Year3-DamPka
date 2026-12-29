import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/services/session_service.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/platform/telegram_service.dart';
import 'package:smart_plant_companion/screens/auth/authentication_gate.dart';
import 'package:smart_plant_companion/screens/auth/authentication_screen.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';

class FakeTelegram implements TelegramService {
  FakeTelegram(this.initData);
  @override
  final String initData;
  int readyCalls = 0;
  @override
  void ready() => readyCalls++;
}

http.Response accepted() => http.Response(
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
    'language switching preserves pending sign-in and translates errors',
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
      final locale = ValueNotifier(const Locale('en'));
      addTearDown(service.dispose);
      addTearDown(locale.dispose);
      final telegram = FakeTelegram('synthetic-launch');
      await tester.pumpWidget(
        ValueListenableBuilder<Locale>(
          valueListenable: locale,
          builder: (context, value, child) => MaterialApp(
            locale: value,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: AuthenticationGate(
              session: service,
              telegram: telegram,
              onOpenTelegram: () {},
              onBrowseLibrary: () {},
              authenticatedBuilder: (_, info, logout) =>
                  const Text('Verified destination'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Verifying your identity'), findsOneWidget);
      locale.value = const Locale('km');
      await tester.pumpAndSettle();
      expect(find.text('កំពុងផ្ទៀងផ្ទាត់គណនី'), findsOneWidget);
      expect(calls, 1);
      expect(telegram.readyCalls, 1);
      pending.complete(
        http.Response('{"error":"telegram_signature_invalid"}', 401),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Sign-in could not'), findsNothing);
      expect(
        find.textContaining('ការបើកតាម Telegram នេះមិនអាចផ្ទៀងផ្ទាត់បាន'),
        findsOneWidget,
      );
      locale.value = const Locale('en');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('This Telegram launch could not be verified'),
        findsOneWidget,
      );
      expect(calls, 1);
      expect(service.sessionInfo, isNull);
    },
  );

  Future<void> show(
    WidgetTester tester,
    SessionService service,
    FakeTelegram telegram, {
    VoidCallback? browse,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: AuthenticationGate(
          session: service,
          telegram: telegram,
          onOpenTelegram: () {},
          onBrowseLibrary: browse ?? () {},
          authenticatedBuilder: (context, info, logout) =>
              const Scaffold(body: Text('Verified destination')),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('a second resume while checking cannot show a stale success', (
    tester,
  ) async {
    final first = Completer<http.Response>();
    final latest = Completer<http.Response>();
    var checks = 0;
    final service = SessionService(
      api: SessionApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('telegram-auth')) return accepted();
          checks++;
          return checks == 1 ? first.future : latest.future;
        }),
      ),
    );
    addTearDown(service.dispose);
    await show(tester, service, FakeTelegram('synthetic-launch'));
    await tester.pumpAndSettle();
    expect(find.text('Verified destination'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('Verified destination'), findsNothing);
    }
    first.complete(
      http.Response(
        jsonEncode({
          'user_id': '12345678-1234-1234-1234-123456789abc',
          'expires_at': DateTime.now()
              .toUtc()
              .add(const Duration(hours: 1))
              .toIso8601String(),
        }),
        200,
      ),
    );
    await tester.pump();
    expect(checks, 2);
    expect(find.text('Verified destination'), findsNothing);
    latest.complete(http.Response('{"error":"invalid_session"}', 401));
    await tester.pumpAndSettle();
    expect(
      find.text('Verified destination', skipOffstage: false),
      findsNothing,
    );
    expect(service.sessionInfo, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  final errors = {
    'launch_already_used': AuthenticationScreenState.invalidLaunch,
    'invalid_or_expired_telegram_data': AuthenticationScreenState.invalidLaunch,
    'invalid_telegram_user': AuthenticationScreenState.invalidLaunch,
    'duplicate_fields': AuthenticationScreenState.invalidLaunch,
    'session_rate_limited': AuthenticationScreenState.rateLimited,
    'server_error': AuthenticationScreenState.serverUnavailable,
    'server_configuration_error': AuthenticationScreenState.serverUnavailable,
    'database_unavailable': AuthenticationScreenState.serverUnavailable,
    'invalid_response': AuthenticationScreenState.serverUnavailable,
    'unknown_secret_error': AuthenticationScreenState.serverUnavailable,
    'network_timeout': AuthenticationScreenState.networkFailure,
  };
  for (final entry in errors.entries) {
    testWidgets(
      '${entry.key} selects the correct error screen without retrying',
      (tester) async {
        var requests = 0;
        var opens = 0;
        final service = SessionService(
          api: SessionApi(
            client: MockClient((request) async {
              requests++;
              if (entry.key == 'network_timeout') {
                throw TimeoutException('secret');
              }
              if (entry.key == 'invalid_response') {
                return http.Response('{}', 200);
              }
              return http.Response(jsonEncode({'error': entry.key}), 400);
            }),
          ),
        );
        addTearDown(service.dispose);
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: AuthenticationGate(
              session: service,
              telegram: FakeTelegram('synthetic-launch'),
              onOpenTelegram: () => opens++,
              onBrowseLibrary: () {},
              authenticatedBuilder: (_, info, logout) =>
                  const Text('Verified destination'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<AuthenticationScreen>(find.byType(AuthenticationScreen))
              .state,
          entry.value,
        );
        await tester.tap(find.byType(FilledButton));
        await tester.pump(const Duration(seconds: 30));
        expect(opens, 1);
        expect(requests, 1);
        expect(service.sessionInfo, isNull);
        expect(find.text('Verified destination'), findsNothing);
        expect(find.textContaining('secret'), findsNothing);
      },
    );
  }

  testWidgets('ordinary browser makes no request and shows required screen', (
    tester,
  ) async {
    final service = SessionService(
      api: SessionApi(
        client: MockClient((_) async => fail('No request expected')),
      ),
    );
    addTearDown(service.dispose);
    final telegram = FakeTelegram('');
    await show(tester, service, telegram);
    expect(telegram.readyCalls, 1);
    expect(find.text('Please open through Telegram'), findsOneWidget);
    expect(find.text('Verified destination'), findsNothing);
  });

  testWidgets('pending request stays loading then opens verified destination', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    var calls = 0;
    final service = SessionService(
      api: SessionApi(
        client: MockClient((request) {
          calls++;
          expect(jsonDecode(request.body), {'initData': 'synthetic-launch'});
          return response.future;
        }),
      ),
    );
    addTearDown(service.dispose);
    await show(tester, service, FakeTelegram('synthetic-launch'));
    expect(find.text('Connecting securely'), findsNWidgets(2));
    expect(find.text('Verified destination'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(calls, 1);
    response.complete(accepted());
    await tester.pumpAndSettle();
    expect(find.text('Verified destination'), findsOneWidget);
    expect(service.sessionInfo, isNotNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('session expiry removes the authenticated destination', (
    tester,
  ) async {
    final service = SessionService(
      api: SessionApi(
        client: MockClient((_) async {
          final body = jsonDecode(accepted().body) as Map<String, dynamic>;
          body['expires_at'] = DateTime.now()
              .toUtc()
              .add(const Duration(seconds: 2))
              .toIso8601String();
          return http.Response(jsonEncode(body), 200);
        }),
      ),
    );
    addTearDown(service.dispose);
    await show(tester, service, FakeTelegram('synthetic-launch'));
    await tester.pumpAndSettle();
    expect(find.text('Verified destination'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('Verified destination'), findsNothing);
    expect(find.text('Your session has ended'), findsNWidgets(2));
  });

  testWidgets('existing session is checked and rejected 401 stays locked', (
    tester,
  ) async {
    var logins = 0;
    var checks = 0;
    final service = SessionService(
      api: SessionApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('telegram-auth')) {
            logins++;
            return accepted();
          }
          checks++;
          expect(jsonDecode(request.body), {'action': 'session.status'});
          return http.Response('{"error":"invalid_session"}', 401);
        }),
      ),
    );
    addTearDown(service.dispose);
    await service.signIn('synthetic-launch');
    await show(tester, service, FakeTelegram('synthetic-launch'));
    await tester.pumpAndSettle();
    expect(logins, 1);
    expect(checks, 1);
    expect(service.sessionInfo, isNull);
    expect(find.text('Verified destination'), findsNothing);
    expect(find.text('Your session has ended'), findsNWidgets(2));
  });

  for (final network in [false, true]) {
    testWidgets(
      '${network ? 'network' : 'signature'} failure never unlocks or retries',
      (tester) async {
        var calls = 0;
        final service = SessionService(
          api: SessionApi(
            client: MockClient((request) async {
              calls++;
              if (network) {
                throw http.ClientException('raw-secret-must-not-appear');
              }
              return http.Response(
                '{"error":"telegram_signature_invalid"}',
                401,
              );
            }),
          ),
        );
        addTearDown(service.dispose);
        await show(tester, service, FakeTelegram('synthetic-launch'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 5));
        expect(calls, 1);
        expect(service.sessionInfo, isNull);
        expect(find.text('Verified destination'), findsNothing);
        expect(find.textContaining('raw-secret'), findsNothing);
        expect(
          tester
              .widget<AuthenticationScreen>(find.byType(AuthenticationScreen))
              .state,
          network
              ? AuthenticationScreenState.networkFailure
              : AuthenticationScreenState.invalidLaunch,
        );
      },
    );
  }

  testWidgets(
    'public browse and late login cannot navigate after gate is removed',
    (tester) async {
      final pending = Completer<http.Response>();
      final service = SessionService(
        api: SessionApi(client: MockClient((_) => pending.future)),
      );
      addTearDown(service.dispose);
      var browses = 0;
      await show(
        tester,
        service,
        FakeTelegram('synthetic-launch'),
        browse: () => browses++,
      );
      await tester.tap(find.byType(OutlinedButton));
      expect(browses, 1);
      expect(service.sessionInfo, isNull);
      await tester.pumpWidget(
        const MaterialApp(home: Text('Public destination')),
      );
      pending.complete(accepted());
      await tester.pumpAndSettle();
      expect(find.text('Public destination'), findsOneWidget);
      expect(find.text('Verified destination'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
