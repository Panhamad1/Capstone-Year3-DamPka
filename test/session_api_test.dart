import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/app_session.dart';
import 'package:smart_plant_companion/data/models/garden_setup_draft.dart';
import 'package:smart_plant_companion/data/models/plant_details_preview_data.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';
import 'package:smart_plant_companion/data/services/garden_setup_service.dart';
import 'package:smart_plant_companion/data/models/session_exception.dart';
import 'package:smart_plant_companion/platform/session_api.dart';

import '../tool/library_mock_catalogue.dart';

const userId = '12345678-1234-1234-1234-123456789abc';
final token = List.filled(43, 'a').join();

class _SessionGardenStore implements GardenSetupStore {
  const _SessionGardenStore(this.api);
  final SessionApi api;

  @override
  Future<GardenSetupReceipt> save(GardenSetupOperation operation) =>
      api.createGarden(token, operation);
}

Map<String, dynamic> authResponse() => {
  'success': true,
  'session_token': token,
  'expires_at': '2030-01-01T00:00:00Z',
  'user': {'user_id': userId, 'display_name': 'Test gardener'},
};

TypeMatcher<SessionException> errorCode(String code) => isA<SessionException>()
    .having((error) => error.code, 'safe error code', code);

void main() {
  test(
    'private save sends a stable UUID and permits a plant without a stage',
    () async {
      final requests = <Map<String, dynamic>>[];
      final api = SessionApi(
        functionsBaseUrl: Uri.parse('http://127.0.0.1:7357/'),
        client: MockClient((request) async {
          expect(request.url.path, '/dampka-api');
          expect(request.headers['authorization'], 'Bearer $token');
          expect(request.headers['apikey'], isNull);
          requests.add(jsonDecode(request.body) as Map<String, dynamic>);
          return requests.length == 1
              ? http.Response('{"error":"database_unavailable"}', 503)
              : http.Response('{"garden_entry_id":"$userId"}', 200);
        }),
      );
      addTearDown(api.close);
      final service = GardenSetupService(_SessionGardenStore(api));
      final draft = GardenSetupDraft(
        details: PlantDetailsPreviewData(
          plant: PlantSummary.fromJson({
            ...libraryMockPlants.first,
            'plant_id': 'D',
          }),
          applicableStages: const [],
        ),
        nickname: '',
        startDate: DateTime(2026, 12, 16),
        stage: null,
        conditions: const {GrowingCondition.place: 'Balcony'},
        checkIntervalDays: null,
      );
      final operation = service.prepare(draft);
      expect(
        operation.id,
        matches(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      );
      await expectLater(
        service.save(operation),
        throwsA(errorCode('database_unavailable')),
      );
      expect((await service.save(operation)).entryId, userId);
      expect(
        requests,
        List.filled(2, {
          'action': 'gardens.create',
          'operation_id': operation.id,
          'plant_id': 'D',
          'start_date': '2026-12-16',
          'nickname': '',
          'stage_id': null,
          'check_days': null,
          'conditions': {'growing_place': 'Balcony'},
        }),
      );
    },
  );
  test(
    'session model rejects malformed identity, token and timezone-less expiry',
    () {
      for (final change in [
        {'session_token': 'not-a-session'},
        {'expires_at': '2030-01-01T00:00:00'},
        {
          'user': {'user_id': 'another-user'},
        },
      ]) {
        expect(
          () => AppSession.fromJson({...authResponse(), ...change}),
          throwsFormatException,
        );
      }
      final session = AppSession.fromJson(authResponse());
      expect(session.info.expiresAt.isUtc, isTrue);
      expect(session.toString(), isNot(contains(token)));
    },
  );

  test('sign-in uses the verified endpoint and sends no privileged credentials', () async {
    final api = SessionApi(
      client: MockClient((request) async {
        expect(
          request.url.toString(),
          'https://kugffyrzcegwykinenjs.supabase.co/functions/v1/telegram-auth',
        );
        expect(jsonDecode(request.body), {'initData': 'synthetic-launch'});
        expect(request.headers['authorization'], isNull);
        expect(request.headers['apikey'], isNull);
        return http.Response(jsonEncode(authResponse()), 200);
      }),
    );
    addTearDown(api.close);
    final session = await api.signIn('synthetic-launch');
    expect(session.info.userId, userId);
    expect(session.accessToken, token);
  });

  test(
    'private request sends the opaque session, without a claimed owner',
    () async {
      final api = SessionApi(
        client: MockClient((request) async {
          expect(request.url.path, '/functions/v1/dampka-api');
          expect(request.headers['authorization'], 'Bearer $token');
          expect(jsonDecode(request.body), {'action': 'session.status'});
          return http.Response(
            jsonEncode({
              'user_id': userId,
              'expires_at': '2030-01-01T00:00:00Z',
            }),
            200,
          );
        }),
      );
      addTearDown(api.close);
      expect((await api.checkSession(token)).userId, userId);
    },
  );

  test('a non-JSON private 401 still identifies an invalid session', () async {
    final api = SessionApi(
      client: MockClient((request) async {
        return http.Response('<html>unauthorized</html>', 401);
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.checkSession(token),
      throwsA(
        errorCode('invalid_session')
            .having((error) => error.statusCode, 'HTTP status', 401),
      ),
    );
  });

  test('server error bodies are reduced to known safe codes', () async {
    final api = SessionApi(
      client: MockClient((request) async {
        return http.Response(
          jsonEncode({'error': 'sensitive arbitrary server text'}),
          500,
        );
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.signIn('synthetic-launch'),
      throwsA(errorCode('server_error')),
    );
  });

  test(
    'replay and rate-limit responses preserve their status and code',
    () async {
      for (final entry in {
        'launch_already_used': 409,
        'session_rate_limited': 429,
      }.entries) {
        final api = SessionApi(
          client: MockClient((request) async {
            return http.Response(jsonEncode({'error': entry.key}), entry.value);
          }),
        );
        addTearDown(api.close);
        await expectLater(
          api.signIn('synthetic-launch'),
          throwsA(
            errorCode(
              entry.key,
            ).having((error) => error.statusCode, 'HTTP status', entry.value),
          ),
        );
      }
    },
  );

  test('invalid success responses are rejected', () async {
    for (final body in [
      '<html>gateway failure</html>',
      'null',
      '[]',
      '{"success":true}',
    ]) {
      final api = SessionApi(
        client: MockClient((request) async => http.Response(body, 200)),
      );
      addTearDown(api.close);
      await expectLater(
        api.signIn('synthetic-launch'),
        throwsA(errorCode('invalid_response')),
      );
    }
  });

  test('network errors never include the request URL or launch data', () async {
    final api = SessionApi(
      client: MockClient((request) async {
        throw http.ClientException('private-request-content', request.url);
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.signIn('synthetic-launch'),
      throwsA(errorCode('network_error')),
    );
  });

  test('timeout returns a safe code and does not retry sign-in', () async {
    var calls = 0;
    final api = SessionApi(
      timeout: const Duration(milliseconds: 1),
      client: MockClient((request) async {
        calls++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return http.Response(jsonEncode(authResponse()), 200);
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.signIn('synthetic-launch'),
      throwsA(errorCode('network_timeout')),
    );
    expect(calls, 1);
  });

  test('garden summaries parse existing backend keys', () async {
    final api = SessionApi(
      client: MockClient((request) async {
        expect(jsonDecode(request.body), {'action': 'gardens.list'});
        return http.Response(
          jsonEncode({
            'entries': [
              {
                'garden_entry_id': 'synthetic-entry',
                'plant_id': 'PLANT-001',
                'nickname': 'Desk',
                'start_date': '2026-12-16',
                'status': 'stopped',
              },
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(api.close);
    final entries = await api.listGardens(token);
    expect(entries.single.nickname, 'Desk');
    expect(entries.single.plantId, 'PLANT-001');
    expect(entries.single.startDate, DateTime(2026, 12, 16));
    expect(entries.single.active, isFalse);
  });

  test('logout-all requires an acknowledged server result', () async {
    final api = SessionApi(
      client: MockClient((request) async {
        expect(jsonDecode(request.body), {'action': 'session.logout_all'});
        return http.Response('{"success":false}', 200);
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.logout(token, allSessions: true),
      throwsA(errorCode('invalid_response')),
    );
  });
}
