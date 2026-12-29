import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/data/models/garden_setup_draft.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';
import 'package:smart_plant_companion/data/services/garden_setup_service.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/screens/library/garden_setup_flow.dart';
import 'package:smart_plant_companion/screens/library/garden_preview_screen.dart';

import '../tool/garden_setup_mock.dart';
import '../tool/library_mock_catalogue.dart';
import '../tool/plant_details_mock.dart';
import 'garden_setup_service_test.dart' show PendingStore;
import 'library_results_flow_test.dart' as flow;

Finder choice(String label) => find.descendant(
  of: find.widgetWithText(GardenChoice, label),
  matching: find.byType(OutlinedButton),
);

AppLocalizations strings(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(GardenSetupFlow)));

Future<void> mount(
  WidgetTester tester,
  GardenSetupService service, {
  String locale = 'en',
  ValueChanged<GardenSetupReceipt>? onSaved,
  int plantIndex = 3,
  GlobalKey? captureKey,
  double scale = 1,
  Widget? home,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => RepaintBoundary(
        key: captureKey,
        child: MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
      home:
          home ??
          GardenSetupFlow(
            details: mockPlantDetails(
              PlantSummary.fromJson(libraryMockPlants[plantIndex]),
            ),
            service: service,
            onSaved: onSaved ?? (_) {},
          ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> review(WidgetTester tester, {String nickname = 'My Chili'}) async {
  final s = strings(tester);
  await flow.tap(tester, find.text(s.gardenContinuePlan));
  await tester.enterText(
    find.byKey(const ValueKey('garden-nickname')),
    nickname,
  );
  await flow.tap(tester, find.text(s.gardenContinueConditions));
  await flow.tap(tester, find.text(s.gardenReviewReminders));
}

void main() {
  testWidgets(
    'keyboard leaves setup, condition and interval actions reachable',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await mount(tester, GardenSetupService(MockGardenSetupStore()));
      final s = strings(tester);
      await flow.tap(tester, find.text(s.gardenContinuePlan));
      await tester.enterText(
        find.byKey(const ValueKey('garden-nickname')),
        'Phone plant',
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text(s.gardenContinueConditions)).bottom,
        lessThanOrEqualTo(400),
      );
      await flow.tap(tester, find.text(s.gardenContinueConditions));
      await flow.tap(tester, choice(s.gardenClimate));
      await tester.enterText(
        find.byKey(const ValueKey('condition-climate')),
        'My observation',
      );
      expect(
        tester.getRect(find.text(s.gardenSaveConditions)).bottom,
        lessThanOrEqualTo(400),
      );
      await flow.tap(tester, find.text(s.gardenSaveConditions));
      await flow.tap(tester, find.text(s.gardenReviewReminders));
      await flow.tap(tester, find.text(s.gardenCustomInterval));
      await tester.enterText(
        find.byKey(const ValueKey('garden-custom-days')),
        '4',
      );
      expect(
        tester.getRect(find.text(s.gardenUseInterval)).bottom,
        lessThanOrEqualTo(400),
      );
      await flow.tap(tester, find.text(s.gardenUseInterval));
      expect(tester.takeException(), isNull);
      await flow.closePreview(tester);
    },
  );
  setUpAll(() async {
    for (final font in {
      'Inter': 'assets/fonts/Inter.ttf',
      'Kantumruy Pro': 'assets/fonts/KantumruyPro.ttf',
    }.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
  });
  testWidgets(
    'Library opens add flow, cancel returns to selected plant; confirmed save opens mock garden',
    (tester) async {
      await flow.openExamples(tester);
      await flow.scrollToCard(tester, 'Mint');
      await flow.tap(tester, find.text('Mint'));
      await flow.tap(tester, find.text('Add to My Garden'));
      expect(find.byType(GardenSetupFlow), findsOneWidget);
      await flow.tap(tester, find.text('Back'));
      expect(find.text('Mentha spp.'), findsOneWidget);
      await flow.tap(tester, find.text('Add to My Garden'));
      await review(tester, nickname: 'Kitchen Mint');
      await flow.tap(tester, find.text('Save plant'));
      expect(find.text('Change saved'), findsOneWidget);
      await flow.tap(tester, find.text('Continue'));
      expect(find.byType(GardenPreviewScreen), findsOneWidget);
      expect(find.text('Kitchen Mint'), findsOneWidget);
      expect(find.text('Your plants · 1'), findsOneWidget);
      await flow.tap(tester, find.text('Add'));
      expect(find.byType(GardenSetupFlow), findsNothing);
      await flow.closePreview(tester);
    },
  );
  testWidgets('nickname validation, date selection and Back preserve draft', (
    tester,
  ) async {
    final store = MockGardenSetupStore();
    await mount(tester, GardenSetupService(store));
    final s = strings(tester);
    await flow.tap(tester, find.text(s.gardenContinuePlan));
    await tester.enterText(
      find.byKey(const ValueKey('garden-nickname')),
      'x' * 101,
    );
    await flow.tap(tester, find.text(s.gardenContinueConditions));
    expect(find.text(s.gardenNicknameError), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('garden-nickname')),
      'Balcony plant',
    );
    await flow.tap(tester, choice(s.gardenStartDate));
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await flow.tap(tester, find.text('1').first);
    await flow.tap(tester, find.text('OK'));
    await flow.tap(tester, find.text(s.gardenContinueConditions));
    await flow.tap(tester, find.text(s.back));
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('garden-nickname')))
          .controller!
          .text,
      'Balcony plant',
    );
    await flow.tap(tester, find.text(s.gardenContinueConditions));
    await flow.tap(tester, find.text(s.gardenReviewReminders));
    await flow.tap(tester, find.text(s.gardenSavePlant));
    expect(store.entries.single.draft.startDate.day, 1);
    expect(store.entries.single.draft.checkIntervalDays, isNull);
    await flow.closePreview(tester);
  });
  testWidgets(
    'applicable stages only; condition drafts cancel or commit independently',
    (tester) async {
      final store = MockGardenSetupStore();
      await mount(tester, GardenSetupService(store), plantIndex: 0);
      final s = strings(tester);
      await flow.tap(tester, find.text(s.gardenContinuePlan));
      await flow.tap(tester, choice(s.gardenStage));
      expect(find.text(s.gardenStageFlower), findsNothing);
      await flow.tap(tester, find.text(s.gardenStageActive));
      await flow.tap(tester, find.text(s.gardenContinueConditions));
      await flow.tap(tester, choice(s.gardenClimate));
      await tester.enterText(
        find.byKey(const ValueKey('condition-place')),
        'Discarded',
      );
      await flow.tap(tester, find.text(s.back));
      expect(
        tester
            .widget<GardenChoice>(
              find.widgetWithText(GardenChoice, s.gardenPlace),
            )
            .value,
        s.gardenNotSelected,
      );
      await flow.tap(tester, choice(s.gardenClimate));
      await tester.enterText(
        find.byKey(const ValueKey('condition-place')),
        'My balcony',
      );
      await flow.tap(tester, find.text(s.gardenSaveConditions));
      await flow.tap(tester, find.text(s.gardenReviewReminders));
      await flow.tap(tester, find.text(s.gardenSavePlant));
      expect(store.entries.single.draft.stage?.id, 'ACTIVE');
      expect(store.entries.single.draft.conditions, {
        GrowingCondition.place: 'My balcony',
      });
      await flow.closePreview(tester);
    },
  );
  testWidgets(
    'invalid intervals stay in editor; cancelled choice is not applied; condition changes do not adjust interval',
    (tester) async {
      final store = MockGardenSetupStore();
      await mount(tester, GardenSetupService(store));
      final s = strings(tester);
      await review(tester);
      await flow.tap(tester, find.text(s.gardenCustomInterval));
      for (final value in ['0', '-1', '1.5', 'abc']) {
        await tester.enterText(
          find.byKey(const ValueKey('garden-custom-days')),
          value,
        );
        await flow.tap(tester, find.text(s.gardenUseInterval));
        expect(find.text(s.gardenIntervalError), findsOneWidget);
      }
      await tester.enterText(
        find.byKey(const ValueKey('garden-custom-days')),
        '5',
      );
      await flow.tap(tester, find.text(s.gardenUseInterval));
      await flow.tap(tester, find.text(s.gardenCustomInterval));
      await flow.tap(
        tester,
        find.text('${s.gardenDays}: 7 · ${s.gardenPersonalChoice}'),
      );
      await flow.tap(tester, find.text(s.back));
      expect(
        find.text('${s.gardenDays}: 5 · ${s.gardenPersonalChoice}'),
        findsOneWidget,
      );
      await flow.tap(tester, find.text(s.back));
      await flow.tap(tester, choice(s.gardenClimate));
      await tester.enterText(
        find.byKey(const ValueKey('condition-climate')),
        'Hot today',
      );
      await flow.tap(tester, find.text(s.gardenSaveConditions));
      await flow.tap(tester, find.text(s.gardenReviewReminders));
      await flow.tap(tester, find.text(s.gardenSavePlant));
      expect(store.entries.single.draft.checkIntervalDays, 5);
      await flow.closePreview(tester);
    },
  );
  testWidgets('pending save prevents resubmission and waits for confirmation', (
    tester,
  ) async {
    final store = PendingStore();
    final service = GardenSetupService(store);
    await mount(tester, service);
    final s = strings(tester);
    await review(tester);
    await tester.tap(find.text(s.gardenSavePlant));
    await tester.pump();
    expect(find.text(s.gardenSavingTitle), findsOneWidget);
    expect(find.text(s.gardenSavedTitle), findsNothing);
    expect(find.text(s.back), findsNothing);
    expect(store.calls, 1);
    store.reply.complete(
      GardenSetupReceipt(
        entryId: 'confirmed-mock',
        draft: GardenSetupDraft(
          details: mockPlantDetails(
            PlantSummary.fromJson(libraryMockPlants.last),
          ),
          nickname: 'My Chili',
          startDate: DateTime(2026, 12, 8),
          stage: mockPlantDetails(PlantSummary.fromJson(libraryMockPlants.last))
              .applicableStages
              .first,
          conditions: {},
          checkIntervalDays: null,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(s.gardenSavedTitle), findsOneWidget);
    await flow.closePreview(tester);
  });
  for (final outcome in [
    MockGardenSaveOutcome.failure,
    MockGardenSaveOutcome.lostResponse,
    MockGardenSaveOutcome.expired,
  ]) {
    testWidgets(
      '$outcome retains input, shows no false success and retries without duplicates',
      (tester) async {
        final store = MockGardenSetupStore()..outcome = outcome;
        await mount(tester, GardenSetupService(store));
        final s = strings(tester);
        await review(tester, nickname: 'Retained plant');
        await flow.tap(tester, find.text(s.gardenSavePlant));
        expect(find.text(s.gardenSavedTitle), findsNothing);
        expect(
          find.text(
            outcome == MockGardenSaveOutcome.expired
                ? s.authExpiredTitle
                : s.gardenSaveFailed,
          ),
          findsOneWidget,
        );
        await flow.tap(tester, find.text(s.gardenReviewChange));
        expect(find.text('Retained plant'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        await flow.tap(tester, find.text(s.back));
        store.outcome = MockGardenSaveOutcome.success;
        await flow.tap(tester, find.text(s.libraryRetry));
        expect(find.text(s.gardenSavedTitle), findsOneWidget);
        expect(store.entries, hasLength(1));
        expect(store.entries.single.draft.nickname, 'Retained plant');
        await flow.closePreview(tester);
      },
    );
  }
  for (final locale in ['en', 'km']) {
    for (final narrow in [false, true]) {
      testWidgets(
        '$locale add flow fits ${narrow ? '320 large text' : '390'} with safe areas',
        (tester) async {
          tester.view.physicalSize = narrow
              ? const Size(320, 480)
              : const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPadding);
          final boundary = GlobalKey();
          final store = MockGardenSetupStore();
          final service = GardenSetupService(store);
          await mount(
            tester,
            service,
            locale: locale,
            captureKey: boundary,
            scale: narrow ? 2 : 1,
          );
          final s = strings(tester);
          Future<void> capture(String name) async {
            await tester.pumpAndSettle();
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
                'build/garden_setup_review/$locale-${narrow ? '320' : '390'}-$name.png',
              );
              await file.parent.create(recursive: true);
              await file.writeAsBytes(bytes!.buffer.asUint8List());
              shot.dispose();
            });
          }

          await capture('plan');
          await flow.tap(tester, find.text(s.gardenContinuePlan));
          await capture('setup');
          await flow.tap(tester, find.text(s.gardenContinueConditions));
          await capture('conditions');
          await flow.tap(tester, choice(s.gardenClimate));
          await capture('conditions-edit');
          await flow.tap(tester, find.text(s.gardenSaveConditions));
          await flow.tap(tester, find.text(s.gardenReviewReminders));
          await capture('review');
          await flow.tap(tester, find.text(s.gardenCustomInterval));
          await capture('interval');
          await flow.tap(tester, find.text(s.gardenUseInterval));
          await flow.tap(tester, find.text(s.gardenSavePlant));
          await capture('saved');
          await mount(
            tester,
            service,
            locale: locale,
            captureKey: boundary,
            scale: narrow ? 2 : 1,
            home: GardenPreviewScreen(entries: store.entries, onLibrary: () {}),
          );
          await capture('garden');
          expect(find.text(s.libraryTab), findsOneWidget);
          expect(find.text(s.libraryRemindersTab), findsOneWidget);
          expect(find.text(s.libraryInfoTab), findsOneWidget);
          await flow.closePreview(tester);
        },
      );
    }
  }
}
