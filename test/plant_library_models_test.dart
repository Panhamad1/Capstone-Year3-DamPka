import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/data/models/plant_library_page.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';

// Synthetic contract fixtures: no catalogue research or photo rights are claimed.
Map<String, dynamic> plant({String id = 'TEST-001'}) => {
  'plant_id': id,
  'common_name': 'Fixture plant',
  'scientific_name': 'Fixture scientific name',
  'accepted_name_or_alias': null,
  'khmer_name': null,
  'category': 'Indoor (on table)',
  'difficulty': null,
  'image': null,
};

Map<String, dynamic> photo() => {
  'photo_id': '9223372036854775807',
  'url': 'https://images.example.test/fixture.jpg',
  'creator': 'Synthetic test creator',
  'licence': 'Synthetic test label, not a real licence',
  'source_page_url': 'https://sources.example.test/fixture',
};

Map<String, dynamic> response({
  List<dynamic> plants = const [],
  bool available = false,
  int total = 0,
  int limit = 20,
  int offset = 0,
  int? next,
}) => {
  'success': true,
  'data': {
    'plants': plants,
    'catalogue_available': available,
    'total_matches': total,
    'limit': limit,
    'offset': offset,
    'next_offset': next,
  },
};

void main() {
  test('empty catalogue differs from a search with no matching plants', () {
    final empty = PlantLibraryPage.fromJson(response());
    final noMatches = PlantLibraryPage.fromJson(response(available: true));
    expect(empty.isCatalogueEmpty, isTrue);
    expect(empty.hasNoMatches, isFalse);
    expect(noMatches.isCatalogueEmpty, isFalse);
    expect(noMatches.hasNoMatches, isTrue);
  });

  test(
    'nullable card fields remain missing and Khmer falls back to English',
    () {
      final result = PlantSummary.fromJson(plant());
      expect(result.displayName('en'), 'Fixture plant');
      expect(result.displayName('km'), 'Fixture plant');
      expect(result.difficulty, isNull);
      expect(result.image, isNull);
      expect(result.acceptedNameOrAlias, isNull);
      final translated = PlantSummary.fromJson({
        ...plant(),
        'khmer_name': 'រុក្ខជាតិ',
      });
      expect(translated.displayName('km'), 'រុក្ខជាតិ');
      expect(translated.displayName('en'), 'Fixture plant');
      expect(translated.scientificName, 'Fixture scientific name');
      final blank = PlantSummary.fromJson({...plant(), 'khmer_name': '  '});
      expect(blank.displayName('km'), 'Fixture plant');
    },
  );

  test('all approved categories and difficulties parse', () {
    for (final category in plantLibraryCategories) {
      for (final difficulty in plantLibraryDifficulties) {
        final result = PlantSummary.fromJson({
          ...plant(),
          'category': category,
          'difficulty': difficulty,
        });
        expect(result.category, category);
        expect(result.difficulty, difficulty);
      }
    }
  });

  test(
    'malformed or missing card fields are rejected without echoing data',
    () {
      for (final entry in {
        'plant_id': [' ', null, 1],
        'common_name': ['', null, true],
        'scientific_name': ['', null],
        'category': ['Indoor ornamental', null],
        'difficulty': ['Unknown', 1],
        'khmer_name': [1],
        'accepted_name_or_alias': [false],
        'image': ['not an object'],
      }.entries) {
        for (final value in entry.value) {
          expect(
            () => PlantSummary.fromJson({...plant(), entry.key: value}),
            throwsFormatException,
          );
        }
      }
      for (final key in plant().keys) {
        final incomplete = plant()..remove(key);
        expect(() => PlantSummary.fromJson(incomplete), throwsFormatException);
      }
    },
  );

  test(
    'image preserves bigint precision through JSON and separates source URL',
    () {
      final json = jsonDecode(
        jsonEncode({...plant(), 'image': photo()}),
      ) as Map<String, dynamic>;
      final image = PlantSummary.fromJson(json).image!;
      expect(image.photoId, '9223372036854775807');
      expect(image.url.host, 'images.example.test');
      expect(image.sourcePageUrl.host, 'sources.example.test');
      expect(image.creator, 'Synthetic test creator');
    },
  );

  test('image requires complete attribution and safe HTTPS URLs', () {
    for (final key in photo().keys) {
      for (final value in [null, '', '  ', 42]) {
        expect(
          () => PlantLibraryImage.fromJson({...photo(), key: value}),
          throwsFormatException,
        );
      }
    }
    for (final key in ['url', 'source_page_url']) {
      for (final value in [
        'http://example.test/image',
        'javascript:alert(1)',
        '/relative.jpg',
        'https:///image',
        'https://user:password@example.test/image',
        'https://example.test/a b',
      ]) {
        expect(
          () => PlantLibraryImage.fromJson({...photo(), key: value}),
          throwsFormatException,
        );
      }
    }
  });

  test(
    'photo identifiers must be positive decimal PostgreSQL bigint strings',
    () {
      for (final value in [
        '0',
        '-1',
        '01',
        '1.5',
        '9223372036854775808',
        123,
      ]) {
        expect(
          () => PlantLibraryImage.fromJson({...photo(), 'photo_id': value}),
          throwsFormatException,
        );
      }
    },
  );

  test(
    'first and final pages have correct continuation and immutable results',
    () {
      final first = PlantLibraryPage.fromJson(
        response(
          plants: [
            plant(),
            plant(id: 'TEST-002'),
          ],
          available: true,
          total: 3,
          limit: 2,
          next: 2,
        ),
      );
      expect(first.nextOffset, 2);
      expect(() => first.plants.clear(), throwsUnsupportedError);
      final last = PlantLibraryPage.fromJson(
        response(
          plants: [plant(id: 'TEST-003')],
          available: true,
          total: 3,
          limit: 2,
          offset: 2,
        ),
      );
      expect(last.nextOffset, isNull);
      expect(last.plants.single.plantId, 'TEST-003');
    },
  );

  test('offset beyond results is not mislabeled as a no-match search', () {
    final result = PlantLibraryPage.fromJson(
      response(available: true, total: 1, offset: 20),
    );
    expect(result.plants, isEmpty);
    expect(result.hasNoMatches, isFalse);
    expect(result.nextOffset, isNull);
  });

  test(
    'failed and incomplete envelopes never turn into an empty catalogue',
    () {
      for (final json in <Map<String, dynamic>>[
        {},
        {
          'success': false,
          'error': {'code': 'catalogue_unavailable'},
        },
        {'success': true},
        {'success': 'true', 'data': response()['data']},
      ]) {
        expect(() => PlantLibraryPage.fromJson(json), throwsFormatException);
      }
      for (final key in (response()['data'] as Map<String, dynamic>).keys) {
        final json = response();
        (json['data'] as Map<String, dynamic>).remove(key);
        expect(() => PlantLibraryPage.fromJson(json), throwsFormatException);
      }
    },
  );

  test('malformed pagination and contradictory availability are rejected', () {
    for (final change in <Map<String, dynamic>>[
      {'limit': 0},
      {'limit': 51},
      {'limit': 1.5},
      {'offset': -1},
      {'offset': '0'},
      {'total_matches': -1},
      {'total_matches': true},
      {'catalogue_available': 'false'},
      {'plants': null},
      {'total_matches': 1},
      {'next_offset': 20},
      {
        'catalogue_available': true,
        'total_matches': 2,
        'plants': [plant()],
      },
    ]) {
      final json = response();
      (json['data'] as Map<String, dynamic>).addAll(change);
      expect(() => PlantLibraryPage.fromJson(json), throwsFormatException);
    }
    final json = response(
      plants: [plant()],
      available: true,
      total: 2,
      limit: 1,
    );
    expect(() => PlantLibraryPage.fromJson(json), throwsFormatException);
  });

  test('duplicate, unordered and malformed result rows are rejected', () {
    for (final rows in [
      [plant(), plant()],
      [plant(id: 'TEST-002'), plant()],
      [plant(), 'malformed row'],
    ]) {
      expect(
        () => PlantLibraryPage.fromJson(
          response(plants: rows, available: true, total: 2),
        ),
        throwsFormatException,
      );
    }
  });
}
