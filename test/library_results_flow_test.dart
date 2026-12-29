import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/data/models/plant_library_page.dart';
import 'package:smart_plant_companion/data/models/plant_library_state.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/screens/library/library_filters_screen.dart';
import 'package:smart_plant_companion/screens/library/library_results_screen.dart';
import 'package:smart_plant_companion/screens/library/library_search_screen.dart';

import '../tool/library_preview.dart' as preview;
import '../tool/library_mock_catalogue.dart';

Map<String, dynamic> request({
  String query = '',
  String? category,
  String? difficulty,
}) => {
  'action': 'list',
  'query': query,
  'category': category,
  'difficulty': difficulty,
  'limit': 20,
  'offset': 0,
};

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> scrollToCard(WidgetTester tester, String name) async {
  await tester.scrollUntilVisible(
    find.text(name),
    250,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Future<void> openExamples(WidgetTester tester) async {
  preview.main();
  await tester.pumpAndSettle();
  await tap(tester, find.text('Reply: design examples'));
}

Future<void> closePreview(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets(
    'search action remains reachable with keyboard and safe-area insets',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      tester.view.padding = const FakeViewPadding(top: 24, left: 8, right: 8);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.view.resetPadding);
      String? submitted;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: LibrarySearchScreen(
            initialQuery: '',
            onBack: () {},
            onSearch: (q) => submitted = q,
            onFilters: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), ' Mint ');
      await tap(tester, find.text('Search'));
      expect(submitted, 'Mint');
      expect(tester.takeException(), isNull);
      await closePreview(tester);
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

  test(
    'mock matches common/scientific/alias names, filters and literal wildcards',
    () {
      final cases = [
        (request(), ['PLANT-001', 'PLANT-002', 'PLANT-006', 'PLANT-030']),
        (request(query: 'cApSiCuM'), ['PLANT-030']),
        (request(query: 'mentha'), ['PLANT-006']),
        (request(query: 'dracaena'), ['PLANT-002']),
        (request(query: '%'), <String>[]),
        (request(query: '_'), <String>[]),
        (
          request(category: 'Indoor (on table)', difficulty: 'Easy'),
          ['PLANT-001'],
        ),
        (request(category: 'Indoor (on floor)'), ['PLANT-002']),
        (
          request(category: 'Balcony (edible / herb)', difficulty: 'Easy'),
          ['PLANT-006'],
        ),
        (
          request(category: 'Balcony (edible / herb)', difficulty: 'Medium'),
          ['PLANT-030'],
        ),
        (request(category: 'Balcony (flowers/vines)'), <String>[]),
        (request(category: 'Other'), <String>[]),
        (request(difficulty: 'Hard'), <String>[]),
        (request(query: 'Mint', difficulty: 'Medium'), <String>[]),
      ];
      for (final (input, ids) in cases) {
        final page = PlantLibraryPage.fromJson(libraryMockResponse(input));
        expect(page.plants.map((p) => p.plantId), ids);
        expect(page.catalogueAvailable, isTrue);
        expect(page.totalMatches, ids.length);
        expect(page.plants.every((p) => p.image == null), isTrue);
      }
    },
  );

  testWidgets(
    'example cards keep plant identity and unbuilt tabs do not unlock anything',
    (tester) async {
      await openExamples(tester);
      expect(find.text('DESIGN PREVIEW'), findsOneWidget);
      await scrollToCard(tester, 'Devil’s Ivy / Pothos');
      expect(find.text('Devil’s Ivy / Pothos'), findsOneWidget);
      await scrollToCard(tester, "Chili Pepper / Bird's Eye Chili");
      await tap(tester, find.text("Chili Pepper / Bird's Eye Chili"));
      expect(find.text('Capsicum frutescens'), findsOneWidget);
      await tap(tester, find.text('Back'));
      await tap(tester, find.text('Reminders'));
      expect(
        find.text('Preview only: this section is not connected.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(LibraryResultsScreen), findsOneWidget);
      await closePreview(tester);
    },
  );

  testWidgets(
    'native search submits real text and Back preserves the search draft',
    (tester) async {
      await openExamples(tester);
      await tap(tester, find.byKey(const ValueKey('open-search')));
      await tester.enterText(find.byType(TextField), '  cApSiCuM  ');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(
        find.text("Chili Pepper / Bird's Eye Chili · Capsicum frutescens"),
        findsOneWidget,
      );
      expect(find.text('Devil’s Ivy / Pothos'), findsNothing);
      await tap(tester, find.text('Back'));
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '  cApSiCuM  ',
      );
      await tap(tester, find.text('Back'));
      expect(find.byType(LibrarySearchScreen), findsNothing);
      await closePreview(tester);
    },
  );

  testWidgets('cancelled filter draft leaves current results unchanged', (
    tester,
  ) async {
    await openExamples(tester);
    await tap(tester, find.byKey(const ValueKey('open-categories')));
    await tap(tester, find.byKey(const ValueKey('category:Other')));
    await tap(tester, find.byKey(const ValueKey('difficulty:Hard')));
    await tap(tester, find.text('Back'));
    expect(find.text('All difficulties'), findsOneWidget);
    await scrollToCard(tester, 'Devil’s Ivy / Pothos');
    expect(find.text('Devil’s Ivy / Pothos'), findsOneWidget);
    expect(find.text('Snake Plant'), findsOneWidget);
    await closePreview(tester);
  });

  testWidgets(
    'combined filters produce matching results and retain draft on return',
    (tester) async {
      await openExamples(tester);
      await tap(tester, find.byKey(const ValueKey('open-categories')));
      await tap(
        tester,
        find.byKey(const ValueKey('category:Balcony (edible / herb)')),
      );
      await tap(tester, find.byKey(const ValueKey('difficulty:Medium')));
      await tap(tester, find.text('Apply filters'));
      expect(
        find.text("Chili Pepper / Bird's Eye Chili · Capsicum frutescens"),
        findsOneWidget,
      );
      expect(find.text('Mint · Mentha spp.'), findsNothing);
      await tap(tester, find.text('Change filters'));
      expect(find.byType(LibraryFiltersScreen), findsOneWidget);
      final medium = tester.widget<Semantics>(
        find
            .descendant(
              of: find.byKey(const ValueKey('difficulty:Medium')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(medium.properties.selected, isTrue);
      await closePreview(tester);
    },
  );

  testWidgets(
    'search plus filters can yield no matches; clearing filters preserves query',
    (tester) async {
      await openExamples(tester);
      await tap(tester, find.byKey(const ValueKey('open-search')));
      await tester.enterText(find.byType(TextField), 'Mint');
      await tap(tester, find.text('All five plant categories'));
      await tap(tester, find.byKey(const ValueKey('category:Other')));
      await tap(tester, find.text('Apply filters'));
      expect(find.text('No plants found'), findsOneWidget);
      expect(find.text('No published plants yet'), findsNothing);
      await tap(tester, find.text('Clear filters'));
      expect(find.text('Mint'), findsWidgets);
      expect(find.text('Devil’s Ivy / Pothos'), findsNothing);
      expect(find.text('No plants found'), findsNothing);
      await tap(tester, find.byKey(const ValueKey('open-search')));
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Mint',
      );
      await closePreview(tester);
    },
  );

  testWidgets('clearing search preserves applied category and difficulty', (
    tester,
  ) async {
    await openExamples(tester);
    await tap(tester, find.byKey(const ValueKey('open-categories')));
    await tap(
      tester,
      find.byKey(const ValueKey('category:Balcony (edible / herb)')),
    );
    await tap(tester, find.byKey(const ValueKey('difficulty:Easy')));
    await tap(tester, find.text('Apply filters'));
    await tap(tester, find.text('Clear filters'));
    // Apply again, return to Library through its tab, then submit a name.
    await tap(tester, find.byKey(const ValueKey('open-categories')));
    await tap(
      tester,
      find.byKey(const ValueKey('category:Balcony (edible / herb)')),
    );
    await tap(tester, find.byKey(const ValueKey('difficulty:Easy')));
    await tap(tester, find.text('Apply filters'));
    await tap(tester, find.text('Back'));
    await tap(tester, find.text('Back'));
    await tap(tester, find.byKey(const ValueKey('open-search')));
    await tester.enterText(find.byType(TextField), 'Mint');
    await tap(tester, find.text('Search'));
    await tap(tester, find.text('Clear search'));
    expect(find.text('Easy'), findsOneWidget);
    expect(find.text('Search by plant name...'), findsOneWidget);
    await scrollToCard(tester, 'Mint');
    expect(find.text('Mint'), findsOneWidget);
    expect(find.text("Chili Pepper / Bird's Eye Chili"), findsNothing);
    await closePreview(tester);
  });

  testWidgets('search longer than 100 code points stays in editor', (
    tester,
  ) async {
    await openExamples(tester);
    await tap(tester, find.byKey(const ValueKey('open-search')));
    await tester.enterText(find.byType(TextField), '🌱' * 101);
    await tap(tester, find.text('Search'));
    expect(find.text('Use 100 characters or fewer.'), findsOneWidget);
    expect(find.byType(LibrarySearchScreen), findsOneWidget);
    await closePreview(tester);
  });

  for (final locale in ['en', 'km']) {
    for (final view in [
      'library',
      'search',
      'filters',
      'results',
      'filtered',
      'noMatches',
    ]) {
      testWidgets(
        '$view $locale renders and fits narrow and large-text layouts',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          Widget screen() {
            if (view == 'search') {
              return LibrarySearchScreen(
                initialQuery: 'Chili',
                onBack: () {},
                onSearch: (_) {},
                onFilters: (_) {},
              );
            }
            if (view == 'filters') {
              return LibraryFiltersScreen(
                initialSearch: const PlantLibrarySearch(),
                onBack: () {},
                onApply: (_) {},
              );
            }
            final query = view == 'noMatches'
                ? 'unknown'
                : view == 'results'
                ? 'Chili'
                : '';
            final category = view == 'filtered'
                ? 'Balcony (edible / herb)'
                : null;
            final page = PlantLibraryPage.fromJson(
              libraryMockResponse(request(query: query, category: category)),
            );
            return LibraryResultsScreen(
              state: PlantLibraryState(
                status: page.hasNoMatches
                    ? PlantLibraryStatus.noMatches
                    : PlantLibraryStatus.results,
                search: PlantLibrarySearch(query: query, category: category),
                page: page,
              ),
              mode: view == 'results'
                  ? LibraryResultsMode.search
                  : view == 'filtered'
                  ? LibraryResultsMode.filtered
                  : LibraryResultsMode.library,
              isPreview: true,
              onBack: () {},
              onSearch: () {},
              onFilters: () {},
              onClearSearch: () {},
              onClearFilters: () {},
              onPlantSelected: (_) {},
              onTabSelected: (_) {},
              illustrationBuilder: preview.libraryPreviewIllustration,
            );
          }

          Future<void> show(Size size, double scale) async {
            tester.view.physicalSize = size;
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
                  key: const ValueKey('results-capture'),
                  child: screen(),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }

          await show(const Size(390, 844), 1);
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('results-capture')),
          );
          await tester.runAsync(() async {
            final shot = await boundary.toImage();
            final bytes = await shot.toByteData(format: ui.ImageByteFormat.png);
            final file = File('build/library_review/${view}_$locale.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            shot.dispose();
          });
          if (view == 'library') {
            for (final image in tester.widgetList<Image>(find.byType(Image))) {
              final path = (image.image as AssetImage).assetName;
              expect(File(path).lengthSync(), greaterThan(0));
              if ([
                'pothos',
                'snake_plant',
                'mint',
                'chili',
              ].any((name) => path.endsWith('/$name.png'))) {
                expect(image.width, 120);
                expect(image.height, 120);
              }
            }
          }
          await show(const Size(320, 480), 2);
          if (view == 'filters') {
            expect(
              tester
                  .getRect(
                    find.text(
                      locale == 'en' ? 'Apply filters' : 'អនុវត្តតម្រង',
                    ),
                  )
                  .bottom,
              lessThanOrEqualTo(480),
            );
            await tester.ensureVisible(
              find.byKey(const ValueKey('difficulty:Hard')),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          if (view == 'library') {
            await scrollToCard(tester, "Chili Pepper / Bird's Eye Chili");
            expect(tester.takeException(), isNull);
          }
          await show(const Size(430, 844), 1);
          await closePreview(tester);
        },
      );
    }
  }
}
