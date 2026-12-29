import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/plant_library_state.dart';
import 'package:smart_plant_companion/data/services/plant_library_service.dart';
import 'package:smart_plant_companion/platform/plant_library_api.dart';
import 'package:smart_plant_companion/data/services/session_service.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/screens/app/capstone_home.dart';
import 'package:smart_plant_companion/screens/app/capstone_shell.dart';

import 'authentication_gate_test.dart' show FakeTelegram, accepted;

http.Response page(int offset, {int limit = 1, int total = 2, int? first}) {
  final end = (offset + limit).clamp(0, total);
  return http.Response(
    jsonEncode({
      'success': true,
      'data': {
        'plants': [
          for (var i = offset; i < end; i++)
            {
              'plant_id':
                  'PLANT-${(first ?? i + 1).toString().padLeft(3, '0')}',
              'common_name': 'Synthetic ${first ?? i + 1}',
              'scientific_name': 'Synthetic species',
              'accepted_name_or_alias': null,
              'khmer_name': null,
              'category': 'Other',
              'difficulty': null,
              'image': null,
            },
        ],
        'catalogue_available': true,
        'total_matches': total,
        'limit': limit,
        'offset': offset,
        'next_offset': end < total ? end : null,
      },
    }),
    200,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  test('automatically append filtered results, retain rows on failure and retry only the missing page', () async {
    final requests = <Map<String, dynamic>>[];
    var failNext = true;
    final client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      requests.add(body);
      if (body['offset'] == 1 && failNext) {
        failNext = false;
        return http.Response('', 503);
      }
      return page(body['offset'] as int);
    });
    final service = PlantLibraryService(api: PlantLibraryApi(client: client));
    addTearDown(service.dispose);
    addTearDown(client.close);
    await service.search(query: 'Synthetic', category: 'Other', limit: 1);
    expect(service.state.status, PlantLibraryStatus.results);
    expect(service.state.error, isNotNull);
    final initial = service.state.plants;
    expect(initial.single.plantId, 'PLANT-001');
    await service.retry();
    expect(service.state.error, isNull);
    expect(service.state.plants.map((p) => p.plantId), [
      'PLANT-001',
      'PLANT-002',
    ]);
    expect(initial, hasLength(1));
    await service.refresh();
    expect(service.state.plants, hasLength(2));
    expect(requests.map((r) => r['offset']), [0, 1, 1, 0, 1]);
    expect(
      requests.every(
        (r) => r['query'] == 'Synthetic' && r['category'] == 'Other',
      ),
      isTrue,
    );
  });

  test('a late page cannot append to a different search', () async {
    final requested = Completer<void>();
    final pending = Completer<http.Response>();
    final client = MockClient((request) async {
      final body = jsonDecode(request.body);
      if (body['query'] == 'new') return page(0, total: 1, first: 3);
      if (body['offset'] == 0) return page(0);
      requested.complete();
      return pending.future;
    });
    final service = PlantLibraryService(api: PlantLibraryApi(client: client));
    addTearDown(service.dispose);
    addTearDown(client.close);
    final old = service.search(limit: 1);
    await requested.future;
    expect(service.state.plants, hasLength(1));
    await service.search(query: 'new', limit: 1);
    pending.complete(page(1));
    await old;
    expect(service.state.plants.single.plantId, 'PLANT-003');
  });

  test(
    'reject overlapping pages and restart inconsistent results on retry',
    () async {
      final offsets = <int>[];
      final client = MockClient((request) async {
        final offset = jsonDecode(request.body)['offset'] as int;
        offsets.add(offset);
        return page(offset, first: offsets.length == 2 ? 1 : null);
      });
      final service = PlantLibraryService(api: PlantLibraryApi(client: client));
      addTearDown(service.dispose);
      addTearDown(client.close);
      await service.search(limit: 1);
      expect(service.state.plants, hasLength(1));
      expect(service.state.error?.code, 'invalid_response');
      await service.retry();
      expect(offsets, [0, 1, 0, 1]);
      expect(service.state.plants, hasLength(2));
      expect(service.state.error, isNull);
    },
  );

  testWidgets(
    'scroll through all 30 plants and keep the route on verified return only',
    (tester) async {
      final offsets = <int>[];
      final catalogue = MockClient((request) async {
        final body = jsonDecode(request.body);
        final offset = body['offset'] as int;
        offsets.add(offset);
        return page(offset, limit: body['limit'] as int, total: 30);
      });
      addTearDown(catalogue.close);
      final checks = <Object?>[];
      var check = Completer<http.Response>();
      final session = SessionService(
        api: SessionApi(
          client: MockClient((request) async {
            if (request.url.path.endsWith('/telegram-auth')) return accepted();
            checks.add(jsonDecode(request.body));
            return check.future;
          }),
        ),
      );
      addTearDown(session.dispose);
      final telegram = FakeTelegram('synthetic launch');
      await tester.pumpWidget(
        MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: CapstoneHome(
            session: session,
            telegram: telegram,
            catalogue: PlantLibraryApi(client: catalogue),
            onLanguage: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(offsets, [0, 20]);
      expect(find.text('Synthetic 30'), findsNothing);
      final last = find.text('Synthetic 30');
      await tester.scrollUntilVisible(
        last,
        320,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(last.hitTestable(), findsOneWidget);
      final y = tester.getTopLeft(last).dy;
      expect(find.text('Next plants'), findsNothing);
      expect(find.text('Previous plants'), findsNothing);

      Future<void> suspendAndResume({bool revoked = false}) async {
        check = Completer<http.Response>();
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
          await tester.pump();
          expect(find.byType(CapstoneShell), findsNothing);
          expect(find.byType(SimpleDialog), findsNothing);
          expect(find.text('Connecting securely'), findsNothing);
        }
        check.complete(
          revoked
              ? http.Response('{"error":"invalid_session"}', 401)
              : http.Response(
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
        await tester.pumpAndSettle();
      }

      await suspendAndResume();
      expect(tester.getTopLeft(last).dy, y);
      await tester.tap(find.text('Info'));
      await tester.pumpAndSettle();
      expect(find.text('Language preferences'), findsOneWidget);
      await tester.tap(find.text('Language preferences'));
      await tester.pumpAndSettle();
      expect(find.byType(SimpleDialog), findsOneWidget);
      await suspendAndResume();
      expect(find.byType(SimpleDialog), findsOneWidget);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Language preferences'), findsOneWidget);
      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(last).dy, y);
      await suspendAndResume(revoked: true);
      expect(find.byType(CapstoneShell, skipOffstage: false), findsNothing);
      expect(find.text('Your session has ended'), findsWidgets);
      expect(checks, List.filled(3, {'action': 'session.status'}));
      expect(telegram.readyCalls, 1);
      expect(offsets, [0, 20]);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
