import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/services/session_service.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/main.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/platform/telegram_service.dart';
import 'package:smart_plant_companion/screens/auth/session_logout_screen.dart';
import 'package:smart_plant_companion/screens/auth/session_destination_screen.dart';

class _Telegram implements TelegramService {
  @override
  String get initData => 'synthetic-launch';
  @override
  void ready() {}
}

const _user = '12345678-1234-1234-1234-123456789abc';
http.Response _login({Duration lifetime = const Duration(hours: 1)}) =>
    http.Response(
      jsonEncode({
        'success': true,
        'session_token': List.filled(43, 'a').join(),
        'expires_at': DateTime.now().toUtc().add(lifetime).toIso8601String(),
        'user': {'user_id': _user},
      }),
      200,
    );

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final font in {
      'Inter': 'assets/fonts/Inter.ttf',
      'Kantumruy Pro': 'assets/fonts/KantumruyPro.ttf',
    }.entries) {
      await (FontLoader(font.key)..addFont(
            Future.value(
              ByteData.sublistView(await File(font.value).readAsBytes()),
            ),
          ))
          .load();
    }
  });

  for (final all in [false, true]) {
    final entry = all ? 'Sign out everywhere' : 'Sign out';
    final confirm = all ? 'Confirm sign out everywhere' : 'Confirm sign out';
    testWidgets('$entry: cancel sends no request and keeps the session', (
      tester,
    ) async {
      var requests = 0;
      final service = SessionService(
        api: SessionApi(
          client: MockClient((request) async {
            requests++;
            return _login();
          }),
        ),
      );
      addTearDown(service.dispose);
      await tester.pumpWidget(MyApp(session: service, telegram: _Telegram()));
      await tester.pumpAndSettle();
      await _tap(tester, entry);
      expect(find.text(confirm), findsOneWidget);
      expect(service.sessionInfo, isNotNull);
      await _tap(tester, 'Cancel');
      expect(find.text('Telegram session active'), findsOneWidget);
      expect(requests, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets(
      '$entry: clears access before acknowledgement and cannot resume or replay',
      (tester) async {
        final pending = Completer<http.Response>();
        final actions = <String>[];
        final service = SessionService(
          api: SessionApi(
            client: MockClient((request) async {
              if (request.url.path.endsWith('telegram-auth')) {
                actions.add('login');
                return _login();
              }
              actions.add(
                (jsonDecode(request.body) as Map)['action'] as String,
              );
              return pending.future;
            }),
          ),
        );
        addTearDown(service.dispose);
        await tester.pumpWidget(MyApp(session: service, telegram: _Telegram()));
        await tester.pumpAndSettle();
        await _tap(tester, entry);
        // Two rapid taps must still issue only one logout request.
        await tester.tap(find.text(confirm));
        await tester.tap(find.text(confirm));
        await tester.pumpAndSettle();
        expect(service.sessionInfo, isNull);
        expect(find.text('Telegram session active'), findsNothing);
        expect(find.text('Signing out'), findsNWidgets(4));
        expect(
          tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
          isNull,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        pending.complete(http.Response('{"success":true}', 200));
        await tester.pumpAndSettle();
        expect(find.text('You have signed out'), findsNWidgets(3));
        await _tap(tester, 'Browse Plant Library');
        await _tap(tester, 'Back');
        expect(find.text('You have signed out'), findsNWidgets(3));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(find.text('You have signed out'), findsNWidgets(3));
        expect(actions, [
          'login',
          all ? 'session.logout_all' : 'session.logout',
        ]);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  for (final failure in [
    'offline',
    'timeout',
    'server',
    'malformed',
    'rejected-all',
    'revoked-single',
  ]) {
    testWidgets(
      'logout $failure clears access and reports server outcome honestly',
      (tester) async {
        final service = SessionService(
          api: SessionApi(
            client: MockClient((request) async {
              if (request.url.path.endsWith('telegram-auth')) return _login();
              switch (failure) {
                case 'offline':
                  throw http.ClientException('sensitive synthetic error');
                case 'timeout':
                  throw TimeoutException('sensitive synthetic error');
                case 'server':
                  return http.Response('{"error":"operation_failed"}', 503);
                case 'malformed':
                  return http.Response('{"success":false}', 200);
                default:
                  return http.Response('{"error":"invalid_session"}', 401);
              }
            }),
          ),
        );
        addTearDown(service.dispose);
        await tester.pumpWidget(MyApp(session: service, telegram: _Telegram()));
        await tester.pumpAndSettle();
        final all = failure == 'rejected-all';
        await _tap(tester, all ? 'Sign out everywhere' : 'Sign out');
        await _tap(
          tester,
          all ? 'Confirm sign out everywhere' : 'Confirm sign out',
        );
        expect(service.sessionInfo, isNull);
        expect(find.text('Telegram session active'), findsNothing);
        if (failure == 'revoked-single') {
          expect(find.text('You have signed out'), findsNWidgets(3));
        } else {
          expect(find.text('Server sign-out not confirmed'), findsNWidgets(2));
          expect(find.text('You have signed out'), findsNothing);
        }
        expect(find.textContaining('sensitive synthetic'), findsNothing);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(find.text('Telegram session active'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets(
    'expiry while confirmation is open locks access and removes confirmation',
    (tester) async {
      final service = SessionService(
        api: SessionApi(
          client: MockClient(
            (request) async => _login(lifetime: const Duration(seconds: 5)),
          ),
        ),
      );
      addTearDown(service.dispose);
      await tester.pumpWidget(MyApp(session: service, telegram: _Telegram()));
      await tester.pumpAndSettle();
      await _tap(tester, 'Sign out');
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text('Your session has ended'), findsNWidgets(2));
      expect(find.text('Confirm sign out'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final locale in ['en', 'km']) {
    testWidgets(
      'account actions $locale remain usable at small size and large text',
      (tester) async {
        var single = 0;
        var all = 0;
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
            home: SessionDestinationScreen(
              verified: true,
              onAction: () {},
              onSignOut: () => single++,
              onSignOutAll: () => all++,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await _tap(tester, locale == 'en' ? 'Sign out' : 'ចាកចេញពីគណនី');
        await _tap(
          tester,
          locale == 'en' ? 'Sign out everywhere' : 'ចាកចេញពីគ្រប់ឧបករណ៍',
        );
        expect(single, 1);
        expect(all, 1);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
    for (final state in SessionLogoutState.values) {
      testWidgets(
        '$state $locale matches the shared Figma layout and scrolls at large text',
        (tester) async {
          Future<void> show(Size size, double scale) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            await tester.pumpWidget(
              MaterialApp(
                locale: Locale(locale),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: RepaintBoundary(
                  key: const ValueKey('logout-capture'),
                  child: SessionLogoutScreen(
                    state: state,
                    onPrimary: () {},
                    onSecondary: () {},
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
          }

          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await show(const Size(390, 844), 1);
          if (const bool.fromEnvironment('LOGOUT_CAPTURE')) {
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('logout-capture')),
            );
            await tester.runAsync(() async {
              final shot = await boundary.toImage();
              final bytes = await shot.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final file = File(
                'build/logout_review/${state.name}_$locale.png',
              );
              await file.parent.create(recursive: true);
              await file.writeAsBytes(bytes!.buffer.asUint8List());
              shot.dispose();
            });
          }
          expect(tester.takeException(), isNull);
          await show(const Size(320, 480), 2);
          expect(tester.takeException(), isNull);
          final buttons = find.byType(OutlinedButton);
          await tester.ensureVisible(buttons.last);
          await tester.pumpAndSettle();
          expect(tester.getSize(buttons.last).height, greaterThanOrEqualTo(52));
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
