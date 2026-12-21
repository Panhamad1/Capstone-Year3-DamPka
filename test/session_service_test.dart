import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/session_exception.dart';
import 'package:smart_plant_companion/data/services/session_service.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/platform/telegram_service.dart';

const userId = '12345678-1234-1234-1234-123456789abc';
final token = List.filled(43, 'a').join();
final fixedNow = DateTime.utc(2026, 11, 29);

http.Response loginResult() => http.Response(
  jsonEncode({
    'success': true,
    'session_token': token,
    'expires_at': '2026-12-06T00:00:00Z',
    'user': {'user_id': userId, 'display_name': 'Test gardener'},
  }),
  200,
);

Matcher code(String value) =>
    isA<SessionException>().having((error) => error.code, 'code', value);

SessionService serviceFor(
  Future<http.Response> Function(http.Request) handle, {
  DateTime Function()? now,
}) {
  return SessionService(
    api: SessionApi(client: MockClient(handle)),
    now: now ?? () => fixedNow,
  );
}

void main() {
  test('restored credentials require server verification and cannot survive logout in flight', () async {
    final pending = Completer<http.Response>();
    var calls = 0;
    final service = serviceFor((request) async {
      calls++;
      expect(jsonDecode(request.body), {'action': 'session.status'});
      expect(request.headers['authorization'], 'Bearer $token');
      return pending.future;
    });
    addTearDown(service.dispose);
    await expectLater(
      service.restoreSession('claimed-user-id'),
      throwsA(code('invalid_session')),
    );
    expect(calls, 0);
    final work = service.restoreSession(token);
    expect(service.sessionInfo, isNull);
    await service.logout();
    pending.complete(
      http.Response(
        jsonEncode({'user_id': userId, 'expires_at': '2026-12-06T00:00:00Z'}),
        200,
      ),
    );
    await expectLater(work, throwsA(code('invalid_session')));
    expect(service.sessionInfo, isNull);
  });
  test('restored verified identity uses the same expiry and private-request guards', () async {
    var calls = 0;
    var now = fixedNow;
    final service = serviceFor((request) async {
      calls++;
      return http.Response(
        jsonEncode({'user_id': userId, 'expires_at': '2026-12-06T00:00:00Z'}),
        200,
      );
    }, now: () => now);
    addTearDown(service.dispose);
    await service.restoreSession(token);
    expect(service.sessionInfo!.userId, userId);
    now = DateTime.utc(2026, 12, 6);
    await expectLater(
      service.gardenDashboard(),
      throwsA(code('invalid_session')),
    );
    expect(calls, 1);
  });
  test('native Telegram adapter safely reports an unavailable launch', () {
    final telegram = createTelegramService();
    expect(telegram.initData, isEmpty);
    expect(telegram.ready, returnsNormally);
  });

  test('empty launch data makes no network request', () async {
    final service = serviceFor(
      (request) async => fail('Network must not be called'),
    );
    addTearDown(service.dispose);
    await expectLater(service.signIn(''), throwsA(code('open_in_telegram')));
    expect(service.requiresFreshLaunch, isFalse);
  });

  test('successful login is held in memory and duplicate login does not issue sessions', () async {
    var calls = 0;
    final service = serviceFor((request) async {
      calls++;
      return loginResult();
    });
    addTearDown(service.dispose);
    await service.signIn('synthetic-launch');
    await service.signIn('synthetic-launch');
    expect(calls, 1);
    expect(service.sessionInfo?.userId, userId);
    expect(service.displayName, 'Test gardener');
  });

  test(
    'failed sign-in is never automatically repeated with consumed launch data',
    () async {
      var calls = 0;
      final service = serviceFor((request) async {
        calls++;
        throw http.ClientException('offline');
      });
      addTearDown(service.dispose);
      await expectLater(
        service.signIn('synthetic-launch'),
        throwsA(code('network_error')),
      );
      await expectLater(
        service.signIn('synthetic-launch'),
        throwsA(code('reopen_telegram')),
      );
      expect(service.requiresFreshLaunch, isTrue);
      expect(calls, 1);
    },
  );

  test('expiry is enforced before private network requests', () async {
    var now = fixedNow;
    var calls = 0;
    final service = serviceFor((request) async {
      calls++;
      return loginResult();
    }, now: () => now);
    addTearDown(service.dispose);
    await service.signIn('synthetic-launch');
    now = DateTime.utc(2026, 12, 6);
    expect(service.sessionInfo, isNull);
    await expectLater(service.listGardens(), throwsA(code('invalid_session')));
    expect(calls, 1);
  });

  test('backend unauthorized response clears the local session', () async {
    final service = serviceFor((request) async {
      return request.url.path.endsWith('telegram-auth')
          ? loginResult()
          : http.Response('{"error":"invalid_session"}', 401);
    });
    addTearDown(service.dispose);
    await service.signIn('synthetic-launch');
    await expectLater(
      service.verifySession(),
      throwsA(code('invalid_session')),
    );
    expect(service.sessionInfo, isNull);
  });

  test('server identity change is rejected', () async {
    final service = serviceFor((request) async {
      return request.url.path.endsWith('telegram-auth')
          ? loginResult()
          : http.Response(
              jsonEncode({
                'user_id': '22345678-1234-1234-1234-123456789abc',
                'expires_at': '2026-12-06T00:00:00Z',
              }),
              200,
            );
    });
    addTearDown(service.dispose);
    await service.signIn('synthetic-launch');
    await expectLater(
      service.verifySession(),
      throwsA(code('invalid_response')),
    );
    expect(service.sessionInfo, isNull);
  });

  test('offline logout clears local access but reports unconfirmed server revocation', () async {
    final service = serviceFor((request) async {
      if (request.url.path.endsWith('telegram-auth')) return loginResult();
      throw http.ClientException('offline');
    });
    addTearDown(service.dispose);
    await service.signIn('synthetic-launch');
    await expectLater(service.logout(), throwsA(code('logout_not_confirmed')));
    expect(service.sessionInfo, isNull);
    expect(service.requiresFreshLaunch, isTrue);
  });

  test('an invalid session cannot confirm logout of other devices', () async {
    final service = serviceFor(
      (request) async => request.url.path.endsWith('telegram-auth')
          ? loginResult()
          : http.Response('{"error":"invalid_session"}', 401),
    );
    addTearDown(service.dispose);
    await service.signIn('synthetic-launch');
    await expectLater(
      service.logout(allSessions: true),
      throwsA(code('logout_not_confirmed')),
    );
    expect(service.sessionInfo, isNull);
  });

  test('already-revoked logout counts as a completed local logout', () async {
    final service = serviceFor(
      (request) async => request.url.path.endsWith('telegram-auth')
          ? loginResult()
          : http.Response('{"error":"invalid_session"}', 401),
    );
    addTearDown(service.dispose);
    await service.signIn('synthetic-launch');
    await service.logout();
    expect(service.sessionInfo, isNull);
  });

  test(
    'late sign-in cannot restore a logged-out session and is revoked',
    () async {
      final pending = Completer<http.Response>();
      var revocations = 0;
      final service = serviceFor((request) async {
        if (request.url.path.endsWith('telegram-auth')) return pending.future;
        expect(jsonDecode(request.body), {'action': 'session.logout'});
        revocations++;
        return http.Response('{"success":true}', 200);
      });
      addTearDown(service.dispose);
      final login = service.signIn('synthetic-launch');
      await service.logout();
      pending.complete(loginResult());
      await login;
      expect(service.sessionInfo, isNull);
      expect(revocations, 1);
    },
  );

  test('concurrent sign-in is rejected without a second request', () async {
    final pending = Completer<http.Response>();
    var calls = 0;
    final service = serviceFor((request) async {
      calls++;
      return pending.future;
    });
    addTearDown(service.dispose);
    final login = service.signIn('synthetic-launch');
    await expectLater(
      service.signIn('synthetic-launch'),
      throwsA(code('operation_in_progress')),
    );
    pending.complete(loginResult());
    await login;
    expect(calls, 1);
  });

  test('late private response after logout is rejected', () async {
    final pending = Completer<http.Response>();
    final service = serviceFor((request) async {
      if (request.url.path.endsWith('telegram-auth')) return loginResult();
      if (jsonDecode(request.body)['action'] == 'gardens.list') {
        return pending.future;
      }
      return http.Response('{"success":true}', 200);
    });
    addTearDown(service.dispose);
    await service.signIn('synthetic-launch');
    final list = service.listGardens();
    final expectation = expectLater(list, throwsA(code('invalid_session')));
    await service.logout();
    pending.complete(http.Response('{"entries":[]}', 200));
    await expectation;
  });
}
