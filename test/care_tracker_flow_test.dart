import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/data/models/care_tracker_data.dart';
import 'package:smart_plant_companion/data/services/care_tracker_service.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/screens/garden/care_tracker_flow.dart';
import 'package:smart_plant_companion/screens/garden/care_tracker_forms.dart';
import 'package:smart_plant_companion/screens/library/garden_setup_flow.dart';

import 'library_results_flow_test.dart' as flow;
import 'my_garden_service_test.dart' show gardenEntry;
import 'care_tracker_service_test.dart' show trackerNow, trackerService;

AppLocalizations words(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(CareTrackerFlow)));
Future<void> mountTracker(
  WidgetTester tester,
  CareTrackerService service, {
  String locale = 'en',
  double scale = 1,
  GlobalKey? boundary,
  Widget? editor,
}) async {
  service.open(gardenEntry());
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => RepaintBoundary(
        key: boundary,
        child: MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) =>
                      editor ??
                      CareTrackerFlow(
                        service: service,
                        entryId: 'entry-a',
                        onLibrary: () =>
                            Navigator.of(context).popUntil((r) => r.isFirst),
                      ),
                ),
              ),
              child: const Text('Open tracker'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await flow.tap(tester, find.text('Open tracker'));
}

Future<void> finish(WidgetTester tester, String save) async {
  await flow.tap(tester, find.text(save));
  expect(find.text('Change saved'), findsOneWidget);
  await flow.tap(tester, find.text('Continue'));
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
    'dry selection does not save, check advances only its reminder, watering requires its own record',
    (tester) async {
      final service = trackerService();
      addTearDown(service.dispose);
      await mountTracker(tester, service);
      await flow.tap(tester, find.text('Record check'));
      expect(find.text('Select an observation first'), findsOneWidget);
      await flow.tap(tester, find.text('Dry'));
      expect(service.read('entry-a').records, isEmpty);
      await finish(tester, 'Save observation');
      var data = service.read('entry-a');
      expect(data.records.single.kind, CareRecordKind.observation);
      expect(data.records.single.moisture, MoistureObservation.dry);
      expect(data.nextDue(data.task('check')!), DateTime(2026, 12, 12));
      await flow.tap(tester, find.text('Record care'));
      await flow.tap(tester, find.text('Watered'));
      await finish(tester, 'Confirm watered');
      data = service.read('entry-a');
      expect(data.records, hasLength(2));
      expect(
        data.records.where((r) => r.kind == CareRecordKind.watered),
        hasLength(1),
      );
      expect(data.nextDue(data.task('check')!), DateTime(2026, 12, 12));
      await flow.closePreview(tester);
    },
  );
  testWidgets(
    'notes cancel safely, save per entry, and history is separate from a note',
    (tester) async {
      final service = trackerService();
      addTearDown(service.dispose);
      service.open(gardenEntry(id: 'other'));
      await mountTracker(tester, service);
      await flow.tap(tester, find.text('Edit note'));
      await tester.enterText(
        find.byKey(const ValueKey('care-note')),
        'Discard me',
      );
      await flow.tap(tester, find.text('Back'));
      expect(service.read('entry-a').note, isEmpty);
      await flow.tap(tester, find.text('Edit note'));
      await tester.enterText(
        find.byKey(const ValueKey('care-note')),
        'My private note',
      );
      await finish(tester, 'Save note');
      expect(service.read('entry-a').note, 'My private note');
      expect(service.read('other').note, isEmpty);
      expect(service.read('entry-a').records, isEmpty);
      await flow.closePreview(tester);
    },
  );
  testWidgets(
    'checklist and milestone saves update progress without predicting growth stage',
    (tester) async {
      final service = trackerService();
      addTearDown(service.dispose);
      await mountTracker(tester, service);
      final stage = service.read('entry-a').draft.stage;
      await flow.tap(tester, find.text('Add step'));
      await tester.enterText(
        find.byKey(const ValueKey('care-item-text')),
        'My first observation',
      );
      await flow.tap(tester, find.byType(CheckboxListTile));
      await finish(tester, 'Save item');
      expect(
        service.read('entry-a').items.single.completedOn,
        DateTime(2026, 12, 9),
      );
      expect(find.text('Checklist progress: 1/1'), findsOneWidget);
      await flow.tap(tester, find.text('Add milestone'));
      await tester.enterText(
        find.byKey(const ValueKey('care-item-text')),
        'My progress',
      );
      await finish(tester, 'Save item');
      expect(
        service
            .read('entry-a')
            .itemsOf(CareItemKind.milestone)
            .single
            .completedOn,
        isNull,
      );
      expect(service.read('entry-a').draft.stage, stage);
      await flow.closePreview(tester);
    },
  );
  testWidgets(
    'plan and task drafts cancel, then save custom task only to the selected entry',
    (tester) async {
      final service = trackerService();
      addTearDown(service.dispose);
      await mountTracker(tester, service);
      Future<void> taskDraft(String name) async {
        await flow.tap(tester, find.text('Edit care plan'));
        await flow.tap(tester, find.text('Add custom task'));
        await tester.enterText(
          find.byKey(const ValueKey('care-task-name')),
          name,
        );
        await flow.tap(tester, find.text('Save task'));
      }

      await taskDraft('Discard task');
      expect(service.read('entry-a').tasks, hasLength(1));
      await flow.tap(tester, find.text('Back'));
      expect(service.read('entry-a').tasks, hasLength(1));
      await taskDraft('My custom task');
      await finish(tester, 'Save care plan');
      expect(service.read('entry-a').tasks, hasLength(2));
      await flow.tap(tester, find.text('Record task completed'));
      await finish(tester, 'Save record');
      expect(
        service.read('entry-a').records.single.kind,
        CareRecordKind.taskDone,
      );
      await flow.closePreview(tester);
    },
  );
  testWidgets(
    'settings conditions and stage drafts cancel; only applicable stages and explicit intervals',
    (tester) async {
      final service = trackerService();
      addTearDown(service.dispose);
      await mountTracker(tester, service);
      await flow.tap(tester, find.text('Manage entry'));
      await flow.tap(tester, find.text('Plant settings'));
      final s = words(tester);
      Finder choice(String label) => find.descendant(
        of: find.widgetWithText(GardenChoice, label),
        matching: find.byType(OutlinedButton),
      );
      await flow.tap(tester, choice(s.gardenStage));
      expect(find.text(s.gardenStageFlower), findsNothing);
      await flow.tap(tester, find.text(s.gardenStageActive));
      await flow.tap(tester, choice(s.gardenPlace));
      await tester.enterText(
        find.byKey(const ValueKey('condition-place')),
        'Balcony',
      );
      await flow.tap(tester, find.text('Save conditions'));
      await finish(tester, 'Save plant settings');
      final data = service.read('entry-a');
      expect(data.draft.stage?.id, 'ACTIVE');
      expect(data.draft.checkIntervalDays, 3);
      expect(data.task('fertilizer'), isNull);
      await flow.closePreview(tester);
    },
  );
  testWidgets(
    'actual fertilizer record does not enable a reminder or reviewed advice',
    (tester) async {
      final service = trackerService();
      addTearDown(service.dispose);
      await mountTracker(tester, service);
      await flow.tap(tester, find.text('Record care'));
      await flow.tap(tester, find.text('Fertilizer applied'));
      await finish(tester, 'Save record');
      expect(
        service.read('entry-a').records.single.kind,
        CareRecordKind.fertilized,
      );
      expect(service.read('entry-a').task('fertilizer'), isNull);
      await flow.closePreview(tester);
    },
  );
  testWidgets(
    'restore guide stays pending and keeps the personal plan intact',
    (tester) async {
      final service = trackerService();
      addTearDown(service.dispose);
      await mountTracker(tester, service);
      await flow.tap(tester, find.text('Edit care plan'));
      await flow.tap(tester, find.text('Restore guide'));
      expect(find.text('Starter guide pending review'), findsOneWidget);
      expect(service.read('entry-a').tasks, hasLength(1));
      await flow.closePreview(tester);
    },
  );
  testWidgets(
    'save failure retains note draft; lost response retry confirms one change',
    (tester) async {
      var outcome = CareWriteOutcome.failure;
      final service = trackerService(outcome: () async => outcome);
      addTearDown(service.dispose);
      await mountTracker(tester, service);
      await flow.tap(tester, find.text('Edit note'));
      await tester.enterText(
        find.byKey(const ValueKey('care-note')),
        'Retained draft',
      );
      await flow.tap(tester, find.text('Save note'));
      expect(find.text('Change was not confirmed saved'), findsOneWidget);
      expect(service.read('entry-a').note, isEmpty);
      outcome = CareWriteOutcome.lostResponse;
      await flow.tap(tester, find.text('Retry'));
      expect(service.read('entry-a').note, 'Retained draft');
      await flow.tap(tester, find.text('Retry'));
      await flow.tap(tester, find.text('Continue'));
      expect(service.read('entry-a').revision, 1);
      await flow.closePreview(tester);
    },
  );
  for (final access in [
    CareTrackerAccess.expired,
    CareTrackerAccess.forbidden,
  ]) {
    testWidgets(
      '$access hides an open private editor and does not save its text',
      (tester) async {
        final service = trackerService();
        addTearDown(service.dispose);
        await mountTracker(tester, service);
        await flow.tap(tester, find.text('Edit note'));
        await tester.enterText(
          find.byKey(const ValueKey('care-note')),
          'Hidden input',
        );
        service.setAccess(access);
        await tester.pumpAndSettle();
        expect(find.text('Hidden input'), findsNothing);
        expect(find.byType(TextField), findsNothing);
        service.setAccess(CareTrackerAccess.active);
        await tester.pumpAndSettle();
        expect(service.read('entry-a').note, isEmpty);
        await flow.closePreview(tester);
      },
    );
  }
  testWidgets(
    'stop and delete require confirmation and preserve another entry',
    (tester) async {
      final service = trackerService();
      addTearDown(service.dispose);
      service.open(gardenEntry(id: 'other'));
      await mountTracker(tester, service);
      await flow.tap(tester, find.text('Stop growing this plant?'));
      await flow.tap(tester, find.text('Cancel'));
      expect(service.read('entry-a').entry.active, isTrue);
      await flow.tap(tester, find.text('Stop growing this plant?'));
      await finish(tester, 'Confirm stop');
      expect(service.read('entry-a').entry.active, isFalse);
      await flow.tap(tester, find.text('Delete this garden entry?'));
      await flow.tap(tester, find.text('Cancel'));
      expect(service.read('entry-a').entry.active, isFalse);
      await flow.tap(tester, find.text('Delete this garden entry?'));
      await finish(tester, 'Confirm delete');
      expect(find.text('Open tracker'), findsOneWidget);
      expect(
        service
            .project([gardenEntry(), gardenEntry(id: 'other')])
            .map((e) => e.id),
        ['other'],
      );
      await flow.closePreview(tester);
    },
  );
  for (final locale in ['en', 'km']) {
    for (final narrow in [false, true]) {
      for (final screen in [
        'home',
        'note',
        'observation',
        'water',
        'plan',
        'task',
        'item',
        'settings',
        'fertilizer',
      ]) {
        testWidgets(
          '$screen $locale ${narrow ? '320 large text' : '390'} renders and scrolls safely',
          (tester) async {
            tester.view.physicalSize = narrow
                ? const Size(320, 480)
                : const Size(390, 844);
            tester.view.devicePixelRatio = 1;
            tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetPadding);
            final service = trackerService();
            addTearDown(service.dispose);
            service.open(gardenEntry());
            await service.save(service.note('entry-a', 'My own plant note'));
            await service.save(
              service.saveItem(
                'entry-a',
                kind: CareItemKind.checklist,
                text: 'My observation',
                completedOn: trackerNow,
              ),
            );
            await service.save(
              service.saveItem(
                'entry-a',
                kind: CareItemKind.milestone,
                text: 'My milestone',
              ),
            );
            final Widget? editor = switch (screen) {
              'note' => TrackerNoteEditor(service: service, entryId: 'entry-a'),
              'observation' => TrackerRecordEditor(
                service: service,
                entryId: 'entry-a',
                kind: CareRecordKind.observation,
              ),
              'water' => TrackerRecordEditor(
                service: service,
                entryId: 'entry-a',
                kind: CareRecordKind.watered,
              ),
              'plan' => TrackerPlanEditor(service: service, entryId: 'entry-a'),
              'task' => TrackerTaskEditor(service: service, entryId: 'entry-a'),
              'item' => TrackerItemEditor(
                service: service,
                entryId: 'entry-a',
                kind: CareItemKind.checklist,
              ),
              'settings' => TrackerSettingsEditor(
                service: service,
                entryId: 'entry-a',
              ),
              'fertilizer' => const TrackerFertilizerEditor(initial: null),
              _ => null,
            };
            final boundary = GlobalKey();
            await mountTracker(
              tester,
              service,
              locale: locale,
              scale: narrow ? 2 : 1,
              boundary: boundary,
              editor: editor,
            );
            expect(tester.takeException(), isNull);
            Future<void> capture(String suffix) async {
              await tester.pumpAndSettle();
              await tester.runAsync(() async {
                final shot =
                    await (boundary.currentContext!.findRenderObject()
                            as RenderRepaintBoundary)
                        .toImage();
                final bytes = await shot.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                final file = File(
                  'build/care_tracker_review/$screen-$locale-${narrow ? '320' : '390'}-$suffix.png',
                );
                await file.parent.create(recursive: true);
                await file.writeAsBytes(bytes!.buffer.asUint8List());
                shot.dispose();
              });
            }

            await capture('top');
            if (screen == 'home') {
              final s = words(tester);
              await tester.ensureVisible(find.text(s.trackerEditNote));
              await capture('notes');
              expect(
                tester.getRect(find.text(s.trackerEditNote)).bottom,
                lessThanOrEqualTo(
                  tester.getRect(find.text(s.trackerRecordCare)).top,
                ),
              );
            } else if (screen == 'note' || screen == 'task') {
              tester.view.viewInsets = const FakeViewPadding(bottom: 120);
              addTearDown(tester.view.resetViewInsets);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              final s = AppLocalizations.of(
                tester.element(
                  find.byType(
                    screen == 'note' ? TrackerNoteEditor : TrackerTaskEditor,
                  ),
                ),
              );
              expect(
                tester
                    .getRect(
                      find.text(
                        screen == 'note'
                            ? s.trackerSaveNote
                            : s.trackerSaveTask,
                      ),
                    )
                    .bottom,
                lessThanOrEqualTo(tester.view.physicalSize.height - 120),
              );
            }
            expect(tester.takeException(), isNull);
            await flow.closePreview(tester);
          },
        );
      }
    }
  }
}
