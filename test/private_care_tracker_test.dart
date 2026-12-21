import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/garden_care_snapshot.dart';
import 'package:smart_plant_companion/data/models/session_exception.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/screens/garden/private_care_tracker_view.dart';

const id = 'f0000000-0000-4000-8000-000000000001';
Map<String, dynamic> response({bool empty = false}) => {
  'entry': {
    'garden_entry_id': id,
    'plant_id': empty ? 'D' : 'A',
    'nickname': empty ? 'Owner D' : 'Owner A',
    'start_date': '2026-12-16',
    'status': 'active',
  },
  'tasks': empty
      ? []
      : [
          {
            'garden_task_id': 'copy-1',
            'item_type': 'Start step',
            'description': 'Saved synthetic step',
            'reminder_enabled': false,
            'is_done': false,
          },
          {
            'garden_task_id': 'copy-2',
            'item_type': 'Care task',
            'description': 'Saved synthetic task',
            'reminder_enabled': false,
            'is_done': false,
          },
        ],
};
Widget app(Future<GardenCareSnapshot> Function() load) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: PrivateCareTrackerView(load: load),
);

void main() {
  test('private API sends owned ID and bearer; rejects absent tasks and wrong identity', () async {
    var data = response();
    final api = SessionApi(
      client: MockClient((request) async {
        expect(jsonDecode(request.body), {
          'action': 'gardens.get',
          'garden_entry_id': id,
        });
        expect(request.headers['authorization'], 'Bearer opaque');
        return http.Response(jsonEncode(data), 200);
      }),
    );
    addTearDown(api.close);
    expect((await api.getGardenCare('opaque', id)).tasks, hasLength(2));
    data = response(empty: true);
    expect((await api.getGardenCare('opaque', id)).tasks, isEmpty);
    data.remove('tasks');
    await expectLater(
      api.getGardenCare('opaque', id),
      throwsA(isA<SessionException>()),
    );
    data = response();
    (data['entry'] as Map)['garden_entry_id'] = 'another';
    await expectLater(
      api.getGardenCare('opaque', id),
      throwsA(isA<SessionException>()),
    );
  });

  testWidgets(
    'A shows two saved copies, D shows an empty plan with no invented check',
    (tester) async {
      for (final empty in [false, true]) {
        await tester.pumpWidget(
          app(
            () async => GardenCareSnapshot.fromJson(response(empty: empty), id),
          ),
        );
        await tester.pumpAndSettle();
        if (empty) {
          expect(find.text('No saved care tasks'), findsOneWidget);
          expect(find.text('Saved synthetic task'), findsNothing);
        } else {
          expect(find.text('Saved synthetic step'), findsOneWidget);
          expect(find.text('Saved synthetic task'), findsOneWidget);
        }
        expect(find.text('Record care'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    },
  );

  testWidgets(
    'failed read stays unavailable and retry shows a confirmed response',
    (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        app(() async {
          if (++calls == 1) throw const SessionException('network_error');
          return GardenCareSnapshot.fromJson(response(empty: true), id);
        }),
      );
      await tester.pumpAndSettle();
      expect(find.text('Garden entry unavailable'), findsOneWidget);
      expect(find.text('No saved care tasks'), findsNothing);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('No saved care tasks'), findsOneWidget);
    },
  );

  testWidgets('resume hides stale private content until reauthorized', (
    tester,
  ) async {
    final pending = Completer<GardenCareSnapshot>();
    var calls = 0;
    await tester.pumpWidget(
      app(
        () => ++calls == 1
            ? Future.value(GardenCareSnapshot.fromJson(response(), id))
            : pending.future,
      ),
    );
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('Saved synthetic step'), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Saved synthetic step'), findsNothing);
    pending.completeError(
      const SessionException('invalid_session', statusCode: 401),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saved synthetic step'), findsNothing);
  });
}
