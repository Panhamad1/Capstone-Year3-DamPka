import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/services/session_service.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/platform/plant_library_api.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/screens/app/capstone_shell.dart';
import 'package:smart_plant_companion/screens/library/library_widgets.dart';
import 'package:smart_plant_companion/screens/garden/my_garden_screen.dart';
import 'package:smart_plant_companion/screens/garden/private_care_tracker_view.dart';
import 'package:smart_plant_companion/screens/info/info_screen.dart';

import 'private_care_tracker_test.dart' show id, response;

void main() {
  testWidgets('Khmer Info is scrollable on a narrow phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var tutorialOpened = false;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('km'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: InfoScreen(
          onTabSelected: (_) {},
          onAccount: () {},
          onLanguage: () {},
          onSync: () {},
          onSources: () {},
          onTutorial: () => tutorialOpened = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final tutorial = find.text('បើកមេរៀនប្រើកម្មវិធី');
    await tester.ensureVisible(tutorial);
    await tester.pumpAndSettle();
    await tester.tap(tutorial);
    expect(tutorialOpened, isTrue);

    await tester.ensureVisible(find.text('គន្លឹះថែទាំសម្រាប់ជាការណែនាំ'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final empty in [false, true]) {
    testWidgets(
      'integrated My Garden opens ${empty ? 'D empty plan' : 'A copied tasks'} through guarded session',
      (tester) async {
        final workspace = {
          ...response(empty: empty),
          'revision': 0,
          'notes': null,
          'records': [],
        };
        final actions = <String>[];
        final session = SessionService(
          api: SessionApi(
            client: MockClient((r) async {
              final body = jsonDecode(r.body);
              actions.add(body['action'] as String);
              final data = switch (body['action']) {
                'session.status' => {
                  'user_id': '12345678-1234-1234-1234-123456789abc',
                  'expires_at': '2099-01-01T00:00:00Z',
                },
                'gardens.list' => {
                  'entries': [workspace['entry']],
                  'reminders': [],
                },
                'gardens.care.get' => workspace,
                _ => throw StateError('Unexpected private write'),
              };
              return http.Response(jsonEncode(data), 200);
            }),
          ),
        );
        final catalogueClient = MockClient(
          (r) async => http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'plants': [],
                'catalogue_available': false,
                'total_matches': 0,
                'limit': 20,
                'offset': 0,
                'next_offset': null,
              },
            }),
            200,
          ),
        );
        addTearDown(session.dispose);
        addTearDown(catalogueClient.close);
        await session.restoreSession('a' * 43);
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: CapstoneShell(
              catalogue: PlantLibraryApi(client: catalogueClient),
              session: session,
              privateEnabled: true,
              onSignIn: (_) => fail('Already verified'),
              onLogout: (_) {},
              onLanguage: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        tester
            .widget<LibraryBottomNavigation>(
              find.byType(LibraryBottomNavigation),
            )
            .onSelected(1);
        await tester.pumpAndSettle();
        final garden = tester.widget<MyGardenScreen>(
          find.byType(MyGardenScreen),
        );
        garden.onEntrySelected!(garden.state.entries.single);
        await tester.pumpAndSettle();
        expect(find.byType(PrivateCareTrackerView), findsOneWidget);
        expect(
          find.text(empty ? 'No saved care tasks' : 'Saved synthetic step'),
          findsOneWidget,
        );
        expect(actions, ['session.status', 'gardens.list', 'gardens.care.get']);
        expect(id, isNotEmpty);
      },
    );
  }
}
