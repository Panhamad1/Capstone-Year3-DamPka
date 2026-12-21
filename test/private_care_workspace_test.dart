import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/garden_care_change.dart';
import 'package:smart_plant_companion/data/models/garden_care_snapshot.dart';
import 'package:smart_plant_companion/data/models/saved_garden_reminder.dart';
import 'package:smart_plant_companion/data/models/session_exception.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/screens/garden/private_care_tracker_view.dart';
import 'package:smart_plant_companion/screens/garden/private_reminders_view.dart';
import 'package:smart_plant_companion/screens/info/info_screen.dart';
import 'package:smart_plant_companion/screens/garden/private_care_history_view.dart';

import 'private_care_tracker_test.dart' show id, response;

Map<String, dynamic> workspace() {
  final data = jsonDecode(jsonEncode(response())) as Map<String, dynamic>;
  data['revision'] = 7;
  data['notes'] = 'My saved note';
  data['records'] = [];
  final task = (data['tasks'] as List)[1] as Map<String, dynamic>;
  task.addAll({
    'record_kind': 'check',
    'interval_days': 3,
    'reminder_enabled': true,
    'last_done_at': null,
  });
  return data;
}

Widget app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);
void main() {
  testWidgets(
    'an empty personal plan can add its own milestone without catalogue links',
    (tester) async {
      final base = GardenCareSnapshot.fromJson(response(empty: true), id);
      final saved = <GardenCareChange>[];
      await tester.pumpWidget(
        app(
          PrivateCareTrackerView(
            load: () async => base,
            change: (change) async {
              saved.add(change);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add milestone'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'My first new leaf');
      await tester.tap(find.text('Save item'));
      await tester.pumpAndSettle();
      expect(saved, hasLength(1));
      expect(saved.single.kind, 'item.create');
      expect(saved.single.toRequest()['payload'], {
        'item_type': 'Milestone',
        'description': 'My first new leaf',
      });
    },
  );
  testWidgets(
    'history pages retain explicit record types and hide while inactive',
    (tester) async {
      final offsets = <int>[];
      await tester.pumpWidget(
        app(
          PrivateCareHistoryView(
            name: 'Owner A',
            load: (offset) async {
              offsets.add(offset);
              return GardenHistoryPage([
                SavedCareRecord(
                  id: 'record-$offset',
                  kind: 'watered',
                  occurredAt: DateTime(2026, 12, 16),
                  note: 'Private history $offset',
                ),
              ], offset == 0 ? 20 : null);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Watered'), findsOneWidget);
      await tester.tap(find.text('Next page'));
      await tester.pumpAndSettle();
      expect(offsets, [0, 20]);
      expect(find.text('Private history 20'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.text('Private history 20'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(offsets, [0, 20, 0]);
    },
  );
  testWidgets(
    'settings save only the selected entry fields and keep task intervals out of the payload',
    (tester) async {
      final base = GardenCareSnapshot.fromJson(workspace(), id);
      final saved = <GardenCareChange>[];
      await tester.pumpWidget(
        app(
          PrivateCareTrackerView(
            load: () async => base,
            change: (change) async {
              saved.add(change);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plant settings'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Garden entry name (optional)'),
        'My renamed A',
      );
      await tester.tap(find.text('Save plant settings'));
      await tester.pumpAndSettle();
      expect(saved, hasLength(1));
      final request = saved.single.toRequest();
      expect(request['action'], 'gardens.entry.save');
      expect(request['kind'], 'settings');
      final payload = request['payload'] as Map;
      expect(payload['nickname'], 'My renamed A');
      expect(payload.containsKey('interval_days'), isFalse);
      expect(payload.containsKey('tasks'), isFalse);
    },
  );
  testWidgets(
    'delete requires confirmation and a conflict reload does not report successful deletion',
    (tester) async {
      final base = GardenCareSnapshot.fromJson(workspace(), id);
      var deleted = false, saves = 0;
      await tester.pumpWidget(
        app(
          PrivateCareTrackerView(
            load: () async => base,
            onDeleted: () => deleted = true,
            change: (change) async {
              saves++;
              expect(change.kind, 'delete');
              throw const SessionException('plan_conflict', statusCode: 409);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete this garden entry?'));
      await tester.pumpAndSettle();
      expect(saves, 0);
      expect(deleted, isFalse);
      await tester.tap(find.text('Confirm delete'));
      await tester.pumpAndSettle();
      expect(saves, 1);
      expect(deleted, isFalse);
      await tester.tap(find.text('Reload saved plan'));
      await tester.pumpAndSettle();
      expect(deleted, isFalse);
      expect(find.text('My saved note'), findsOneWidget);
    },
  );
  test('workspace and reminders use staging actions; writes freeze payload and retry identity', () async {
    final calls = <Map<String, dynamic>>[];
    final data = workspace();
    final api = SessionApi(
      client: MockClient((req) async {
        expect(req.headers['authorization'], 'Bearer opaque');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        calls.add(body);
        return http.Response(
          jsonEncode(switch (body['action']) {
            'gardens.care.get' => data,
            'reminders.list' => {
              'reminders': [
                {'entry': data['entry'], 'task': (data['tasks'] as List)[1]},
              ],
            },
            _ => {'success': true, 'garden_entry_id': id},
          }),
          200,
        );
      }),
    );
    addTearDown(api.close);
    final base = await api.getGardenWorkspace('opaque', id);
    expect(base.revision, 7);
    expect(base.notes, 'My saved note');
    expect(
      (await api.listReminders('opaque')).single.dueOn,
      DateTime(2026, 12, 19),
    );
    final payload = <String, Object?>{'text': 'Personal edit'};
    final change = GardenCareChange(base, 'note', payload);
    payload['text'] = 'Mutated later';
    await api.changeGardenCare('opaque', change);
    await api.changeGardenCare('opaque', change);
    expect(calls[2], calls[3]);
    expect((calls[2]['payload'] as Map)['text'], 'Personal edit');
    expect(calls[2]['expected_revision'], 7);
  });
  test('calendar schedules stop with entry or disabled reminder; invalid schedules fail closed', () {
    var data = workspace();
    var base = GardenCareSnapshot.fromJson(data, id);
    expect(base.tasks[1].nextDue(base.entry), DateTime(2026, 12, 19));
    (data['entry'] as Map)['status'] = 'stopped';
    base = GardenCareSnapshot.fromJson(data, id);
    expect(base.tasks[1].nextDue(base.entry), isNull);
    data = workspace();
    ((data['tasks'] as List)[1] as Map)['interval_days'] = -1;
    expect(() => GardenCareSnapshot.fromJson(data, id), throwsFormatException);
    data = workspace();
    data['revision'] = '7';
    expect(() => GardenCareSnapshot.fromJson(data, id), throwsFormatException);
  });
  testWidgets(
    'recording a check requires moisture; lost-response retry sends the same observation only',
    (tester) async {
      final base = GardenCareSnapshot.fromJson(workspace(), id);
      final saved = <GardenCareChange>[];
      await tester.pumpWidget(
        app(
          PrivateCareTrackerView(
            load: () async => base,
            recordTaskId: 'copy-2',
            change: (change) async {
              saved.add(change);
              throw const SessionException('network_timeout');
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save record'));
      await tester.pumpAndSettle();
      expect(saved, isEmpty);
      await tester.tap(find.text('Dry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save record'));
      await tester.pumpAndSettle();
      expect(saved, hasLength(1));
      expect(
        (saved.single.toRequest()['payload'] as Map)['kind'],
        'observation',
      );
      expect((saved.single.toRequest()['payload'] as Map)['moisture'], 'dry');
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(saved, hasLength(2));
      expect(identical(saved[0], saved[1]), isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.text('Dry'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('My saved note'), findsOneWidget);
    },
  );
  testWidgets(
    'upcoming reminders remain visible when none are due; unavailable never looks empty',
    (tester) async {
      final base = GardenCareSnapshot.fromJson(workspace(), id);
      await tester.pumpWidget(
        app(
          PrivateRemindersView(
            load: () async => [SavedGardenReminder(base.entry, base.tasks[1])],
            now: () => DateTime(2026, 12, 16),
            onTabSelected: (_) {},
            onOpen: (_, _) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No tasks due now'), findsOneWidget);
      expect(find.text('Saved synthetic task'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.text('Saved synthetic task'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        app(
          PrivateRemindersView(
            load: () async => throw const SessionException('network_error'),
            onTabSelected: (_) {},
            onOpen: (_, _) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No tasks due now'), findsNothing);
      expect(find.text('Retry'), findsOneWidget);
    },
  );
  testWidgets(
    'Info offers language/account/sync and the supplied tutorial callback',
    (tester) async {
      var language = false, tutorial = false;
      await tester.pumpWidget(
        app(
          InfoScreen(
            onTabSelected: (_) {},
            onAccount: () {},
            onLanguage: () => language = true,
            onSync: () {},
            onSources: () {},
            onTutorial: () => tutorial = true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Language preferences'));
      expect(language, isTrue);
      final tutorials = find.widgetWithText(
        OutlinedButton,
        'Open app tutorials',
      );
      await tester.ensureVisible(tutorials);
      await tester.tap(tutorials);
      expect(tutorial, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
