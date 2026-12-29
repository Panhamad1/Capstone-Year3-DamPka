import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/data/models/my_garden_state.dart';
import 'package:smart_plant_companion/data/models/garden_entry_summary.dart';
import 'package:smart_plant_companion/data/services/my_garden_service.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/screens/garden/my_garden_screen.dart';
import 'package:smart_plant_companion/screens/garden/my_garden_view.dart';
import 'package:smart_plant_companion/screens/garden/care_tracker_flow.dart';

import '../tool/library_preview.dart' as preview;
import '../tool/my_garden_mock.dart';
import 'my_garden_service_test.dart' show gardenEntry, ControlledGardenSource;
import 'library_results_flow_test.dart' as flow;

final today = DateTime(2026, 12, 8);

Future<void> showGarden(
  WidgetTester tester,
  MyGardenState state, {
  String locale = 'en',
  double scale = 1,
  GlobalKey? captureKey,
  VoidCallback? onLibrary,
  ValueChanged<MyGardenEntry>? onEntry,
  VoidCallback? onReminders,
  VoidCallback? onRetry,
  VoidCallback? onInfo,
  VoidCallback? onSignIn,
  Future<void> Function()? onRefresh,
  bool summaryOnly = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: RepaintBoundary(
        key: captureKey,
        child: MyGardenScreen(
          state: state,
          onLibrary: onLibrary ?? () {},
          onEntrySelected: onEntry ?? (_) {},
          onReminders: onReminders ?? () {},
          onInfo: onInfo ?? () {},
          onRetry: onRetry ?? () {},
          onSignIn: onSignIn ?? () {},
          onRefresh: onRefresh ?? () async {},
          summaryOnly: summaryOnly,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    for (final font in {
      'Inter': 'assets/fonts/Inter.ttf',
      'Kantumruy Pro': 'assets/fonts/KantumruyPro.ttf',
    }.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
  });
  testWidgets(
    'private summary card opens the selected entry without invented reminders',
    (tester) async {
      var opened = false;
      await showGarden(
        tester,
        MyGardenState(
          status: MyGardenStatus.ready,
          today: today,
          entries: [
            MyGardenEntry.fromSummary(
              GardenEntrySummary.fromJson({
                'garden_entry_id': 'owned-entry',
                'plant_id': 'A',
                'nickname': 'Owner A test plant',
                'start_date': '2026-12-16',
                'status': 'stopped',
              }),
            ),
          ],
        ),
        summaryOnly: true,
        onEntry: (_) => opened = true,
      );
      expect(find.text('Owner A test plant'), findsOneWidget);
      expect(find.text('Plant count: 1'), findsOneWidget);
      expect(find.text('Stopped'), findsOneWidget);
      expect(find.text("Today's care"), findsNothing);
      expect(find.text('No task scheduled yet'), findsNothing);
      await flow.tap(tester, find.text('Owner A test plant'));
      expect(opened, isTrue);
    },
  );
  testWidgets('home counts, Add, reminder and Info actions; pull to refresh', (
    tester,
  ) async {
    var library = 0, reminders = 0, info = 0, refresh = 0;
    await showGarden(
      tester,
      MyGardenState(
        status: MyGardenStatus.ready,
        today: today,
        entries: [
          gardenEntry(id: 'late', start: DateTime(2026, 12, 4)),
          gardenEntry(id: 'today'),
          gardenEntry(id: 'soon', start: DateTime(2026, 12, 6)),
          gardenEntry(id: 'off', days: null),
        ],
      ),
      onLibrary: () => library++,
      onReminders: () => reminders++,
      onInfo: () => info++,
      onRefresh: () async {
        refresh++;
      },
    );
    expect(find.text('Overdue: 1'), findsOneWidget);
    expect(find.text('Due today: 1'), findsOneWidget);
    expect(find.text('Upcoming: 1'), findsOneWidget);
    expect(find.text('Plant count: 4'), findsOneWidget);
    await flow.tap(tester, find.text('Add'));
    expect(library, 1);
    await flow.tap(tester, find.text('See reminders'));
    expect(reminders, 1);
    await flow.tap(tester, find.text('Reminders'));
    expect(reminders, 2);
    await flow.tap(tester, find.text('Info'));
    expect(info, 1);
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(refresh, 1);
    await flow.closePreview(tester);
  });
  testWidgets(
    'same-plant entries keep independent identity and Off is not due',
    (tester) async {
      final selected = <String>[];
      await showGarden(
        tester,
        MyGardenState(
          status: MyGardenStatus.ready,
          today: today,
          entries: [
            gardenEntry(id: 'one', nickname: 'My first plant', days: null),
            gardenEntry(id: 'two', nickname: 'My second plant'),
          ],
        ),
        onEntry: (entry) => selected.add(entry.id),
      );
      await flow.tap(tester, find.byKey(const ValueKey('garden-entry-one')));
      await flow.tap(tester, find.byKey(const ValueKey('garden-entry-two')));
      expect(selected, ['one', 'two']);
      expect(find.text('No task scheduled yet'), findsOneWidget);
      expect(find.text('Due today: 1'), findsOneWidget);
      await flow.closePreview(tester);
    },
  );
  testWidgets('empty artwork uses exact Figma geometry and browse callback', (
    tester,
  ) async {
    var library = 0;
    await showGarden(
      tester,
      MyGardenState(status: MyGardenStatus.ready, today: today),
      onLibrary: () => library++,
    );
    expect(find.text('Your garden is empty'), findsOneWidget);
    expect(find.text("Today's care"), findsNothing);
    for (final (name, size) in [
      ('sprout', 48.0),
      ('add', 20.0),
      ('leaf', 22.0),
    ]) {
      final image = tester.widget<Image>(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == 'assets/garden_ui/$name.png',
        ),
      );
      expect(image.width, size);
      expect(image.height, size);
      expect(File('assets/garden_ui/$name.png').lengthSync(), greaterThan(0));
    }
    await flow.tap(tester, find.text('Browse plants'));
    expect(library, 1);
    await flow.closePreview(tester);
  });
  for (final status in [
    MyGardenStatus.loading,
    MyGardenStatus.error,
    MyGardenStatus.sessionRequired,
    MyGardenStatus.forbidden,
  ]) {
    testWidgets('$status hides stale entries and never claims empty', (
      tester,
    ) async {
      var retry = 0, signIn = 0;
      await showGarden(
        tester,
        MyGardenState(
          status: status,
          today: today,
          entries: [gardenEntry(nickname: 'Hidden private name')],
        ),
        onRetry: () => retry++,
        onSignIn: () => signIn++,
      );
      expect(find.text('Hidden private name'), findsNothing);
      expect(find.text('Your garden is empty'), findsNothing);
      if (status == MyGardenStatus.error ||
          status == MyGardenStatus.forbidden) {
        await flow.tap(tester, find.text('Retry'));
        expect(retry, 1);
      }
      if (status == MyGardenStatus.sessionRequired) {
        await flow.tap(tester, find.text('Open in Telegram'));
        expect(signIn, 1);
      }
      await flow.closePreview(tester);
    });
  }
  testWidgets('view loads on open and rechecks when app resumes', (
    tester,
  ) async {
    final source = ControlledGardenSource();
    final service = MyGardenService(source: source, now: () => today);
    addTearDown(service.dispose);
    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MyGardenView(
          service: service,
          onLibrary: () {},
          onEntrySelected: (_) {},
          onReminders: () {},
          onInfo: () {},
          onSignIn: () {},
        ),
      ),
    );
    expect(source.requests, hasLength(1));
    source.requests.first.complete([gardenEntry(nickname: 'Owned plant')]);
    await tester.pumpAndSettle();
    expect(find.text('Owned plant'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(source.requests, hasLength(2));
    expect(find.text('Owned plant'), findsNothing);
    source.requests.last.complete([]);
    await tester.pumpAndSettle();
    expect(find.text('Your garden is empty'), findsOneWidget);
    await flow.closePreview(tester);
  });
  testWidgets('preview scenarios show separate sample and saved gardens', (
    tester,
  ) async {
    preview.main();
    await tester.pumpAndSettle();
    await flow.tap(tester, find.text('Open My Garden'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Your garden is empty'), findsOneWidget);
    Future<void> select(MockGardenView view) async {
      await flow.tap(
        tester,
        find.byWidgetPredicate((w) => w is DropdownButton<MockGardenView>),
      );
      await flow.tap(tester, find.text('Garden view: ${view.name}').last);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    await select(MockGardenView.samples);
    expect(find.text('Balcony Chili'), findsOneWidget);
    expect(find.text('Kitchen Mint'), findsOneWidget);
    await flow.tap(tester, find.text('Kitchen Mint'));
    expect(find.byType(CareTrackerFlow), findsOneWidget);
    expect(
      tester.widget<CareTrackerFlow>(find.byType(CareTrackerFlow)).entryId,
      'sample-garden-mint',
    );
    expect(find.text('Kitchen Mint'), findsOneWidget);
    await flow.tap(tester, find.text('View plant info'));
    expect(find.text('Mentha spp.'), findsOneWidget);
    await flow.tap(tester, find.text('Back'));
    await flow.tap(tester, find.text('My Garden'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await select(MockGardenView.loading);
    expect(find.text('Loading your garden'), findsWidgets);
    expect(find.text('Balcony Chili'), findsNothing);
    await select(MockGardenView.error);
    expect(find.text('Your garden could not be loaded'), findsOneWidget);
    await select(MockGardenView.saved);
    expect(find.text('Your garden is empty'), findsOneWidget);
    await flow.closePreview(tester);
  });
  for (final locale in ['en', 'km']) {
    for (final narrow in [false, true]) {
      for (final scenario in [
        'populated',
        'empty',
        'loading',
        'error',
        'expired',
        'forbidden',
      ]) {
        testWidgets(
          '$scenario $locale ${narrow ? '320 large text' : '390'} layout and safe scrolling',
          (tester) async {
            tester.view.physicalSize = narrow
                ? const Size(320, 480)
                : const Size(390, 844);
            tester.view.devicePixelRatio = 1;
            tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetPadding);
            final status = switch (scenario) {
              'loading' => MyGardenStatus.loading,
              'error' => MyGardenStatus.error,
              'expired' => MyGardenStatus.sessionRequired,
              'forbidden' => MyGardenStatus.forbidden,
              _ => MyGardenStatus.ready,
            };
            final boundary = GlobalKey();
            await showGarden(
              tester,
              MyGardenState(
                status: status,
                today: today,
                entries: scenario == 'populated'
                    ? mockGardenSamples(today)
                    : [],
              ),
              locale: locale,
              scale: narrow ? 2 : 1,
              captureKey: boundary,
            );
            expect(tester.takeException(), isNull);
            await tester.runAsync(() async {
              final shot =
                  await (boundary.currentContext!.findRenderObject()
                          as RenderRepaintBoundary)
                      .toImage();
              final bytes = await shot.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final file = File(
                'build/my_garden_review/$scenario-$locale-${narrow ? '320' : '390'}.png',
              );
              await file.parent.create(recursive: true);
              await file.writeAsBytes(bytes!.buffer.asUint8List());
              shot.dispose();
            });
            if (scenario == 'populated') {
              await tester.ensureVisible(
                find.byKey(const ValueKey('garden-entry-sample-garden-mint')),
              );
              await tester.pumpAndSettle();
              expect(
                tester.getRect(find.text('Kitchen Mint')).bottom,
                lessThanOrEqualTo(
                  tester
                      .getRect(
                        find.text(locale == 'km' ? 'រំលឹក' : 'Reminders'),
                      )
                      .top,
                ),
              );
              await tester.tap(find.text('Kitchen Mint'));
              await tester.pumpAndSettle();
            } else if (scenario == 'empty') {
              final s = AppLocalizations.of(
                tester.element(find.byType(MyGardenScreen)),
              );
              await flow.tap(tester, find.text(s.libraryBrowsePlants));
            }
            expect(tester.takeException(), isNull);
            await flow.closePreview(tester);
          },
        );
      }
    }
  }
}
