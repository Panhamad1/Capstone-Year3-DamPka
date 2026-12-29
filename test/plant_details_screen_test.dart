import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/data/models/plant_details_preview_data.dart';
import 'package:smart_plant_companion/data/models/plant_profile.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/screens/library/plant_details_screen.dart';

import '../tool/library_mock_catalogue.dart';
import '../tool/plant_details_mock.dart';
import 'library_results_flow_test.dart' as flow;

void main() {
  setUpAll(() async {
    for (final font in {
      'Inter': 'assets/fonts/Inter.ttf',
      'Kantumruy Pro': 'assets/fonts/KantumruyPro.ttf',
    }.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
  });

  test('fixtures preserve identity, immutable applicable stages and no approved photos', () {
    for (final raw in libraryMockPlants) {
      final plant = PlantSummary.fromJson(raw);
      final data = mockPlantDetails(plant);
      expect(identical(data.plant, plant), isTrue);
      expect(data.plant.image, isNull);
      expect(
        data.applicableStages.length,
        ['PLANT-006', 'PLANT-030'].contains(plant.plantId) ? 4 : 3,
      );
      expect(() => data.applicableStages.clear(), throwsUnsupportedError);
      expect(
        () => PlantDetailsPreviewData(
          plant: plant,
          applicableStages: [PlantGrowthStage.young, PlantGrowthStage.young],
        ),
        throwsArgumentError,
      );
    }
  });

  testWidgets('catalogue-only details explain unavailable care and stages', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: PlantDetailsScreen(
          catalogueOnly: true,
          data: PlantDetailsPreviewData(
            plant: PlantSummary.fromJson(libraryMockPlants.first),
            applicableStages: const [],
          ),
        ),
      ),
    );

    expect(find.text('Care guide'), findsOneWidget);
    expect(
      find.text('Approved care guidance is unavailable for this plant.'),
      findsOneWidget,
    );
    expect(find.text('Growth stages'), findsOneWidget);
    expect(
      find.text('Growth stages are unavailable for this plant.'),
      findsOneWidget,
    );
    expect(find.text('Growth stage gallery'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets(
    'catalogue credits do not claim the photos are mock illustrations',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: PlantDetailsScreen(
            catalogueOnly: true,
            data: PlantDetailsPreviewData(
              plant: PlantSummary.fromJson(libraryMockPlants.first),
              applicableStages: const [PlantGrowthStage.young],
              profile: PlantProfile(
                fields: {},
                sources: [],
                problems: [],
                stages: {},
              ),
            ),
          ),
        ),
      );
      final s = AppLocalizations.of(
        tester.element(find.byType(PlantDetailsScreen)),
      );
      expect(find.text(s.detailsApprovedPhotos), findsOneWidget);
      expect(find.text(s.detailsIllustrations), findsNothing);
      expect(
        find.textContaining('Catalogue photos appear after approval.'),
        findsNothing,
      );
    },
  );

  testWidgets('catalogue details show returned care and growth stages', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: PlantDetailsScreen(
          catalogueOnly: true,
          data: PlantDetailsPreviewData(
            plant: PlantSummary.fromJson(libraryMockPlants.first),
            applicableStages: const [
              PlantGrowthStage.young,
              PlantGrowthStage.active,
            ],
            careItems: const [
              (
                type: PlantCareItemType.startStep,
                description: 'Synthetic test item A1',
              ),
            ],
          ),
        ),
      ),
    );
    final strings = AppLocalizations.of(
      tester.element(find.byType(PlantDetailsScreen)),
    );
    expect(find.text('Synthetic test item A1'), findsOneWidget);
    expect(find.text(strings.detailsYoung), findsOneWidget);
    expect(find.text(strings.detailsGrowing), findsOneWidget);
    expect(find.text(strings.detailsFlower), findsNothing);
    expect(find.text(strings.detailsCareUnavailable), findsNothing);
    expect(find.text(strings.detailsGrowthStagesUnavailable), findsNothing);
  });

  for (final raw in libraryMockPlants) {
    testWidgets(
      '${raw['plant_id']} opens correct details and returns to library',
      (tester) async {
        await flow.openExamples(tester);
        await flow.scrollToCard(tester, raw['common_name']!);
        await flow.tap(tester, find.text(raw['common_name']!));
        final screen = tester.widget<PlantDetailsScreen>(
          find.byType(PlantDetailsScreen),
        );
        expect(screen.data.plant.plantId, raw['plant_id']);
        expect(find.text(raw['scientific_name']!), findsOneWidget);
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNotNull,
        );
        await flow.tap(tester, find.text('Back'));
        expect(find.byType(PlantDetailsScreen), findsNothing);
        await flow.closePreview(tester);
      },
    );
  }

  testWidgets(
    'search context, gallery selection and credits keep selected identity',
    (tester) async {
      await flow.openExamples(tester);
      await flow.tap(tester, find.byKey(const ValueKey('open-search')));
      await tester.enterText(find.byType(TextField), 'Mint');
      await flow.tap(tester, find.text('Search'));
      await flow.tap(tester, find.text('Mint · Mentha spp.'));
      await flow.tap(tester, find.text('Flower / fruit'));
      expect(find.text('Flower / fruit · reference gallery'), findsOneWidget);
      await flow.tap(tester, find.text('Sources & photo credits'));
      expect(find.text('Mint\nMentha spp.'), findsOneWidget);
      expect(find.text('Research sources'), findsOneWidget);
      expect(find.text('No approved reference photo'), findsOneWidget);
      await flow.tap(tester, find.text('Back'));
      expect(find.text('Flower / fruit · reference gallery'), findsOneWidget);
      await flow.tap(tester, find.text('Back'));
      expect(find.text('Search results'), findsOneWidget);
      expect(find.text('Mint'), findsWidgets);
      await flow.closePreview(tester);
    },
  );

  for (final locale in ['en', 'km']) {
    for (final size in [
      const Size(390, 844),
      const Size(320, 480),
      const Size(430, 932),
    ]) {
      testWidgets('$locale details scroll and render at $size', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPadding);
        final boundary = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(size.width == 320 ? 2 : 1),
              ),
              child: child!,
            ),
            home: RepaintBoundary(
              key: boundary,
              child: PlantDetailsScreen(
                data: mockPlantDetails(
                  PlantSummary.fromJson(libraryMockPlants.last),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final context = tester.element(find.byType(PlantDetailsScreen));
        final s = AppLocalizations.of(context);
        final dir = Directory('build/plant_details_review')
          ..createSync(recursive: true);
        Future<void> capture(String section) async {
          await tester.pumpAndSettle();
          await tester.runAsync(() async {
            final image =
                await (boundary.currentContext!.findRenderObject()
                        as RenderRepaintBoundary)
                    .toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('${dir.path}/$locale-${size.width.toInt()}-$section.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }

        await capture('top');
        await tester.scrollUntilVisible(
          find.text(s.detailsCreditsTitle),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text(s.detailsCreditsTitle));
        await capture('sources');
        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(find.text(s.detailsCreditsTitle)).bottom,
          lessThanOrEqualTo(tester.getRect(find.byType(FilledButton)).top),
        );
        await tester.tap(find.text(s.detailsCreditsTitle));
        await tester.pumpAndSettle();
        expect(find.text(s.detailsResearchSources), findsOneWidget);
        expect(tester.takeException(), isNull);
        await flow.closePreview(tester);
      });
    }
  }
}
