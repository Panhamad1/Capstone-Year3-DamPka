import 'package:smart_plant_companion/data/models/plant_profile.dart';

import 'plant_profile_test.dart' show profileJson;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/plant_details_preview_data.dart';
import 'package:smart_plant_companion/data/models/plant_library_exception.dart';
import 'package:smart_plant_companion/data/models/plant_library_state.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';
import 'package:smart_plant_companion/data/services/plant_library_service.dart';
import 'package:smart_plant_companion/platform/plant_library_api.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/screens/library/plant_details_screen.dart';

import 'plant_library_paging_test.dart' show page;

void main() {
  test('Khmer UI has every message and the same interpolation fields', () {
    Map<String, dynamic> messages(String lang) =>
        (jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
              as Map<String, dynamic>)
          ..removeWhere((key, _) => key.startsWith('@'));
    final en = messages('en'), km = messages('km');
    expect(km.keys.toSet(), en.keys.toSet());
    Set<String?> fields(String value) =>
        RegExp(r'\{(\w+)[,}]').allMatches(value).map((m) => m[1]).toSet();
    for (final key in en.keys) {
      expect(km[key], matches(RegExp(r'[\u1780-\u17ff]')), reason: key);
      expect(km[key], isNot(contains('\uFFFD')), reason: key);
      expect(fields(km[key]), fields(en[key]), reason: key);
    }
  });
  test(
    'public catalogue works offline after a complete load and retries online',
    () async {
      var offline = true;
      final client = MockClient((request) async {
        if (offline) throw http.ClientException('offline');
        return page(0, limit: 2);
      });
      final service = PlantLibraryService(api: PlantLibraryApi(client: client));
      addTearDown(service.dispose);
      addTearDown(client.close);
      await service.search(limit: 2);
      expect(service.state.status, PlantLibraryStatus.error);
      offline = false;
      await service.search(limit: 2);
      offline = true;
      await service.search(query: 'SYNTHETIC 2', category: 'Other', limit: 2);
      expect(service.state.cached, isTrue);
      expect(service.state.plants.single.plantId, 'PLANT-002');
      await service.search(query: 'missing', limit: 2);
      expect(service.state.status, PlantLibraryStatus.noMatches);
      expect(service.state.cached, isTrue);
      await service.search(limit: 2);
      expect(service.state.plants, hasLength(2));
      offline = false;
      await service.retry();
      expect(service.state.cached, isFalse);
      expect(service.state.error, isNull);
    },
  );
  test(
    'only opened profiles survive disconnect and a 404 evicts a profile',
    () async {
      var status = 200;
      final client = MockClient((request) async {
        if (status == 0) throw http.ClientException('offline');
        final response = page(0, total: 1);
        final body = jsonDecode(response.body);
        body['data'].addAll({
          'growth_stage_ids': ['ACTIVE'],
          'care_items': [],
        });
        return http.Response(
          jsonEncode(body),
          status,
          headers: response.headers,
        );
      });
      final service = PlantLibraryService(api: PlantLibraryApi(client: client));
      addTearDown(service.dispose);
      addTearDown(client.close);
      const id = 'PLANT-001';
      expect((await service.details(id)).cached, isFalse);
      status = 0;
      expect((await service.details(id)).cached, isTrue);
      await expectLater(
        service.details('PLANT-002'),
        throwsA(isA<PlantLibraryException>()),
      );
      status = 404;
      expect((await service.details(id)).data, isNull);
      status = 0;
      await expectLater(
        service.details(id),
        throwsA(isA<PlantLibraryException>()),
      );
    },
  );
  test('main photo reuse is limited to the reviewed file and stage', () {
    PlantDetailsPreviewData example(String file) => PlantDetailsPreviewData(
      plant: PlantSummary(
        plantId: 'PLANT-013',
        commonName: 'Hoya',
        scientificName: 'Hoya carnosa',
        category: 'Other',
        image: PlantLibraryImage(
          photoId: '98',
          url: Uri.https(
            'example.org',
            '/dampka-catalogue-images/PLANT-013/$file',
          ),
          creator: 'Creator',
          licence: 'CC0',
          sourcePageUrl: Uri.https('example.org', '/source'),
        ),
      ),
      applicableStages: [
        PlantGrowthStage.young,
        PlantGrowthStage.flowerHarvest,
      ],
    );
    const stage = PlantGrowthStage.flowerHarvest;
    final reviewed = example('main-1ffead04cb345d14.jpg');
    expect(reviewed.referencesFor(stage).single, same(reviewed.plant.image));
    expect(reviewed.generalReferenceFor(stage), isNull);
    expect(reviewed.referencesFor(PlantGrowthStage.young), isEmpty);
    expect(example('new.jpg').referencesFor(stage), isEmpty);
  });
  final photo = PlantLibraryImage(
    photoId: '12',
    url: Uri.https('example.org', '/photo.jpg'),
    creator: 'Creator',
    licence: 'CC0',
    sourcePageUrl: Uri.https('example.org', '/source'),
  );
  final data = PlantDetailsPreviewData(
    profile: PlantProfile.fromJson(profileJson()),
    plant: PlantSummary.fromJson({
      ...jsonDecode(page(0).body)['data']['plants'][0] as Map<String, dynamic>,
      'image': {
        'photo_id': '12',
        'url': photo.url.toString(),
        'creator': photo.creator,
        'licence': photo.licence,
        'source_page_url': photo.sourcePageUrl.toString(),
        'caption': 'Test',
      },
    }),
    applicableStages: [PlantGrowthStage.slowRest, PlantGrowthStage.active],
    stagePhotos: {
      PlantGrowthStage.active: [photo],
    },
  );
  test(
    'only an applicable stage without a specific photo uses the main photo',
    () {
      expect(
        data.generalReferenceFor(PlantGrowthStage.slowRest),
        same(data.plant.image),
      );
      expect(data.generalReferenceFor(PlantGrowthStage.active), isNull);
      expect(data.generalReferenceFor(PlantGrowthStage.young), isNull);
      expect(data.generalReferenceFor(null), isNull);
    },
  );
  for (final lang in ['en', 'km']) {
    testWidgets(
      'small $lang cached details label general photos and hide add',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var retries = 0;
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: PlantDetailsScreen(
              data: data,
              catalogueOnly: true,
              onPreviewAdd: () {},
              onReconnect: () {
                retries++;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        final s = AppLocalizations.of(
          tester.element(find.byType(PlantDetailsScreen)),
        );
        expect(find.text(s.libraryCached), findsOneWidget);
        await tester.ensureVisible(find.text(s.libraryRetry));
        await tester.tap(find.text(s.libraryRetry));
        expect(retries, 1);
        expect(
          tester
              .widget<Scaffold>(find.byType(Scaffold).first)
              .bottomNavigationBar,
          isNull,
        );
        await tester.scrollUntilVisible(
          find.text(s.detailsGeneralPhotoBody),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(s.detailsGeneralPhotoTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
