import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/garden_care_edit.dart';
import 'package:smart_plant_companion/data/models/garden_care_snapshot.dart';
import 'package:smart_plant_companion/data/models/session_exception.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/screens/garden/private_care_tracker_view.dart';

import 'private_care_tracker_test.dart' show response, id;

GardenCareSnapshot snapshot({bool empty = false}) =>
    GardenCareSnapshot.fromJson(response(empty: empty), id);
Widget app(
  Future<void> Function(GardenCareEdit) save, {
  Future<GardenCareSnapshot> Function()? load,
}) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: PrivateCareTrackerView(
    load: load ?? () async => snapshot(),
    save: save,
  ),
);
Future<void> open(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Edit care plan'));
  await tester.tap(find.text('Edit care plan'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'add and remove stay drafts, preserve IDs on retry and permit an empty plan',
    (tester) async {
      final saves = <GardenCareEdit>[];
      await tester.pumpWidget(
        app((edit) async {
          saves.add(edit);
          if (saves.length == 1) {
            throw const SessionException('network_timeout');
          }
        }),
      );
      await tester.pumpAndSettle();
      await open(tester);
      await tester.ensureVisible(find.text('Add custom task'));
      await tester.tap(find.text('Add custom task'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('private-care-text-2')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('private-care-text-2')),
        'My personal task',
      );
      expect(saves, isEmpty);
      await tester.ensureVisible(find.text('Remove task').first);
      await tester.tap(find.text('Remove task').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm delete'));
      await tester.pumpAndSettle();
      expect(saves, isEmpty);
      await tester.tap(find.text('Save care plan'));
      await tester.pumpAndSettle();
      expect(saves.first.tasks.map((t) => t.id), isNot(contains('copy-1')));
      expect(saves.first.original, hasLength(2));
      expect(saves.first.tasks, hasLength(2));
      final newTask = saves.first.tasks.firstWhere(
        (t) => t.description == 'My personal task',
      );
      expect(
        newTask.id,
        matches(RegExp(r'^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$')),
      );
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(identical(saves.first, saves.last), isTrue);
      // Removing every existing item is a valid, explicit empty desired plan.
      final empty = GardenCareEdit.plan(snapshot(), []);
      expect(empty.toRequest()['tasks'], isEmpty);
      expect(empty.toRequest()['expected_tasks'], hasLength(2));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app((edit) async {
          saves.add(edit);
        }, load: () => Future.value(snapshot(empty: true))),
      );
      await tester.pumpAndSettle();
      await open(tester);
      expect(find.text('Add custom task'), findsOneWidget);
    },
  );

  test('API save freezes copies and operation identity across a lost-response retry', () async {
    final descriptions = ['Edited first', 'Edited second'];
    final edit = GardenCareEdit(snapshot(), descriptions);
    descriptions[0] = 'later typing';
    expect(edit.descriptions.first, 'Edited first');
    expect(
      edit.id,
      matches(RegExp(r'^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$')),
    );
    final bodies = <String>[];
    final api = SessionApi(
      client: MockClient((request) async {
        expect(request.headers['authorization'], 'Bearer opaque');
        bodies.add(request.body);
        if (bodies.length == 1) throw http.ClientException('lost');
        return http.Response(
          jsonEncode({'success': true, 'garden_entry_id': id}),
          200,
        );
      }),
    );
    addTearDown(api.close);
    await expectLater(
      api.saveGardenCare('opaque', edit),
      throwsA(isA<SessionException>()),
    );
    await api.saveGardenCare('opaque', edit);
    expect(bodies[0], bodies[1]);
    final body = jsonDecode(bodies.last) as Map;
    expect(body['tasks'], [
      {'garden_task_id': 'copy-1', 'description': 'Edited first'},
      {'garden_task_id': 'copy-2', 'description': 'Edited second'},
    ]);
    expect(body.containsKey('plant_id'), isFalse);
    expect(() => GardenCareEdit(snapshot(), [' ']), throwsArgumentError);
  });

  testWidgets(
    'edit is a draft until Save; retry freezes text and reuses the operation',
    (tester) async {
      final saves = <GardenCareEdit>[];
      var loads = 0;
      await tester.pumpWidget(
        app(
          (edit) async {
            saves.add(edit);
            if (saves.length == 1) {
              throw const SessionException('network_timeout');
            }
          },
          load: () async {
            loads++;
            return snapshot();
          },
        ),
      );
      await tester.pumpAndSettle();
      await open(tester);
      await tester.enterText(
        find.byKey(const ValueKey('private-care-text-0')),
        'My edited copy',
      );
      expect(saves, isEmpty);
      await tester.tap(find.text('Save care plan'));
      await tester.pumpAndSettle();
      expect(saves, hasLength(1));
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('private-care-text-0')),
            )
            .enabled,
        isFalse,
      );
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(saves, hasLength(2));
      expect(identical(saves.first, saves.last), isTrue);
      expect(saves.last.descriptions.first, 'My edited copy');
      expect(loads, 2);
      expect(find.text('Edit care plan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'conflict reloads without resubmitting; D can start a personal plan',
    (tester) async {
      var saves = 0, loads = 0;
      await tester.pumpWidget(
        app(
          (_) async {
            saves++;
            throw const SessionException('plan_conflict', statusCode: 409);
          },
          load: () async {
            loads++;
            return snapshot();
          },
        ),
      );
      await tester.pumpAndSettle();
      await open(tester);
      await tester.tap(find.text('Save care plan'));
      await tester.pumpAndSettle();
      expect(find.text('Reload saved plan'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      await tester.tap(find.text('Reload saved plan'));
      await tester.pumpAndSettle();
      expect(saves, 1);
      expect(loads, 2);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app((_) async {
          fail('D must not save');
        }, load: () async => snapshot(empty: true)),
      );
      await tester.pumpAndSettle();
      expect(find.text('No saved care tasks'), findsOneWidget);
      expect(find.text('Edit care plan'), findsOneWidget);
    },
  );

  testWidgets(
    'cancel writes nothing and an expired save hides the private draft',
    (tester) async {
      var saves = 0;
      await tester.pumpWidget(
        app((_) async {
          saves++;
          throw const SessionException('invalid_session', statusCode: 401);
        }),
      );
      await tester.pumpAndSettle();
      await open(tester);
      await tester.enterText(
        find.byKey(const ValueKey('private-care-text-0')),
        'Private unsaved text',
      );
      // The editor back button cancels its draft, rather than invoking the API.
      final back = find.text('Back');
      await tester.tap(back.last);
      await tester.pumpAndSettle();
      expect(saves, 0);
      await open(tester);
      await tester.tap(find.text('Save care plan'));
      await tester.pumpAndSettle();
      expect(saves, 1);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Private unsaved text'), findsNothing);
    },
  );

  testWidgets(
    'private draft disappears while inactive and resume reauthorizes',
    (tester) async {
      final pending = Completer<GardenCareSnapshot>();
      var loads = 0;
      await tester.pumpWidget(
        app(
          (_) async {},
          load: () => ++loads == 1 ? Future.value(snapshot()) : pending.future,
        ),
      );
      await tester.pumpAndSettle();
      await open(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byType(TextFormField), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      pending.complete(snapshot());
      await tester.pumpAndSettle();
      expect(find.text('Edit care plan'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
    },
  );
}
