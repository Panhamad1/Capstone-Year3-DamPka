import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/plant_details_preview_data.dart';
import 'package:smart_plant_companion/data/models/plant_library_exception.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';
import 'package:smart_plant_companion/platform/plant_library_api.dart';

const jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

Map<String, dynamic> page({
  bool available = false,
  int limit = 20,
  int offset = 0,
}) => {
  'success': true,
  'data': {
    'plants': [],
    'catalogue_available': available,
    'total_matches': 0,
    'limit': limit,
    'offset': offset,
    'next_offset': null,
  },
};

TypeMatcher<PlantLibraryException> code(String value) =>
    isA<PlantLibraryException>().having((e) => e.code, 'safe code', value);

MockClient mockClient(Future<http.Response> Function(http.Request) handler) {
  final client = MockClient(handler);
  addTearDown(client.close);
  return client;
}

void main() {
  test('the orchid article links its photo and licence to distinct pages', () {
    const article =
        'https://journalcra.com/sites/default/files/issue-pdf/22031.pdf';
    final photo = PlantLibraryImage.fromJson({
      'photo_id': '24',
      'url': 'https://example.org/photo.jpg',
      'source_page_url': '$article#page=4',
      'creator': 'Ho Thi Nga, Bui Thanh Hoa and Tran Van Minh',
      'licence': 'CC BY (version unspecified)',
    });
    expect(photo.sourcePageUrl.fragment, 'page=4');
    expect(photo.licenceUrl.toString(), '$article#page=1');
  });

  test(
    'details request uses the exact ID and handles a missing plant',
    () async {
      final api = PlantLibraryApi(
        client: mockClient((request) async {
          expect(jsonDecode(request.body), {
            'action': 'detail',
            'plant_id': 'A',
          });
          return http.Response(
            '{"error":"plant_not_found"}',
            404,
            headers: jsonHeaders,
          );
        }),
      );
      expect(await api.getPlantDetails('A'), isNull);
      await expectLater(
        api.getPlantDetails('A/D'),
        throwsA(code('invalid_request')),
      );
    },
  );

  test('detail response parses reviewed items and applicable stages', () async {
    final details = page(available: true, limit: 1);
    final data = details['data'] as Map<String, dynamic>;
    data.addAll({
      'total_matches': 1,
      'plants': [
        {
          'plant_id': 'A',
          'common_name': 'Synthetic A',
          'scientific_name': 'Test A',
          'category': 'Other',
          'difficulty': 'Easy',
          'accepted_name_or_alias': null,
          'khmer_name': null,
          'image': null,
        },
      ],
      'care_items': [
        {'item_type': 'Start step', 'description': 'Synthetic test item A1'},
      ],
      'growth_stage_ids': ['YOUNG', 'ACTIVE'],
    });
    final api = PlantLibraryApi(
      client: mockClient(
        (_) async =>
            http.Response(jsonEncode(details), 200, headers: jsonHeaders),
      ),
    );
    final plant = (await api.getPlantDetails('A'))!;
    expect(plant.plant.plantId, 'A');
    expect(plant.careItems.single.type, PlantCareItemType.startStep);
    expect(plant.careItems.single.description, 'Synthetic test item A1');
    expect(plant.applicableStages, [
      PlantGrowthStage.young,
      PlantGrowthStage.active,
    ]);

    await expectLater(
      api.getPlantDetails('D'),
      throwsA(code('invalid_response')),
    );
    data['growth_stage_ids'] = ['YOUNG', 'YOUNG'];
    await expectLater(
      api.getPlantDetails('A'),
      throwsA(code('invalid_response')),
    );
    data['growth_stage_ids'] = [];
    data['care_items'] = [
      {'item_type': 'Care task', 'description': ' '},
    ];
    await expectLater(
      api.getPlantDetails('A'),
      throwsA(code('invalid_response')),
    );
  });

  test(
    'known HTTP failure does not wait for stream cancellation cleanup',
    () async {
      final cancelled = Completer<void>();
      final cleanup = Completer<void>();
      final body = StreamController<List<int>>(
        onCancel: () {
          cancelled.complete();
          return cleanup.future;
        },
      );
      final client = MockClient.streaming((request, stream) async {
        await stream.drain<void>();
        return http.StreamedResponse(body.stream, 503);
      });
      addTearDown(client.close);
      final api = PlantLibraryApi(client: client);
      await expectLater(
        api.listPlants(),
        throwsA(code('catalogue_unavailable')),
      );
      await cancelled.future;
      cleanup.complete();
      await body.close();
    },
  );
  test('public POST sends only contract fields, without credentials', () async {
    final api = PlantLibraryApi(
      client: mockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'https://kugffyrzcegwykinenjs.supabase.co/functions/v1/plant-library',
        );
        expect(request.followRedirects, isFalse);
        expect(request.headers['content-type'], 'application/json');
        expect(request.headers['accept'], 'application/json');
        expect(request.headers['authorization'], isNull);
        expect(request.headers['apikey'], isNull);
        expect(jsonDecode(request.body), {
          'action': 'list',
          'query': '',
          'category': null,
          'difficulty': null,
          'limit': 20,
          'offset': 0,
        });
        return http.Response(jsonEncode(page()), 200, headers: jsonHeaders);
      }),
    );
    expect((await api.listPlants()).isCatalogueEmpty, isTrue);
  });

  test(
    'search is trimmed and literal wildcard characters are preserved',
    () async {
      final api = PlantLibraryApi(
        client: mockClient((request) async {
          expect(jsonDecode(request.body), {
            'action': 'list',
            'query': 'ឈ្មោះ % _',
            'category': 'Other',
            'difficulty': 'Hard',
            'limit': 5,
            'offset': 10,
          });
          return http.Response(
            jsonEncode(page(available: true, limit: 5, offset: 10)),
            200,
            headers: jsonHeaders,
          );
        }),
      );
      expect(
        (await api.listPlants(
          query: '  ឈ្មោះ % _  ',
          category: 'Other',
          difficulty: 'Hard',
          limit: 5,
          offset: 10,
        )).hasNoMatches,
        isTrue,
      );
    },
  );

  test('all five categories and three difficulties can be requested', () async {
    var calls = 0;
    final api = PlantLibraryApi(
      client: mockClient((request) async {
        calls++;
        return http.Response(jsonEncode(page()), 200, headers: jsonHeaders);
      }),
    );
    for (final category in plantLibraryCategories) {
      for (final difficulty in plantLibraryDifficulties) {
        await api.listPlants(category: category, difficulty: difficulty);
      }
    }
    expect(calls, 15);
  });

  test('invalid requests fail locally before any HTTP call', () async {
    var calls = 0;
    final api = PlantLibraryApi(
      client: mockClient((request) async {
        calls++;
        throw StateError('Must not send invalid requests');
      }),
    );
    final requests = [
      () => api.listPlants(query: 'x' * 101),
      () => api.listPlants(category: 'Indoor ornamental'),
      () => api.listPlants(category: ''),
      () => api.listPlants(difficulty: 'Unknown'),
      () => api.listPlants(limit: 0),
      () => api.listPlants(limit: 51),
      () => api.listPlants(offset: -1),
    ];
    for (final request in requests) {
      await expectLater(request(), throwsA(code('invalid_request')));
    }
    expect(calls, 0);
  });

  test('search limit counts Unicode code points, not UTF-16 units', () async {
    var calls = 0;
    final api = PlantLibraryApi(
      client: mockClient((request) async {
        calls++;
        return http.Response(
          jsonEncode(page(limit: 50)),
          200,
          headers: jsonHeaders,
        );
      }),
    );
    await api.listPlants(query: '🌱' * 100, limit: 50);
    await expectLater(
      api.listPlants(query: '🌱' * 101),
      throwsA(code('invalid_request')),
    );
    expect(calls, 1);
  });

  test('populated JSON response reaches the existing plant model', () async {
    final json = page(available: true);
    (json['data'] as Map<String, dynamic>).addAll({
      'total_matches': 1,
      'plants': [
        {
          'plant_id': 'TEST-001',
          'common_name': 'Synthetic plant',
          'scientific_name': 'Synthetic scientific name',
          'accepted_name_or_alias': null,
          'khmer_name': null,
          'category': 'Other',
          'difficulty': null,
          'image': null,
        },
      ],
    });
    final api = PlantLibraryApi(
      client: mockClient(
        (request) async =>
            http.Response(jsonEncode(json), 200, headers: jsonHeaders),
      ),
    );
    final result = await api.listPlants();
    expect(result.plants.single.plantId, 'TEST-001');
    expect(result.plants.single.image, isNull);
    expect(result.hasNoMatches, isFalse);
  });

  test(
    'HTTP errors keep safe codes and statuses even for HTML bodies',
    () async {
      for (final entry in {
        400: 'invalid_request',
        405: 'method_not_allowed',
        415: 'unsupported_media_type',
        429: 'rate_limited',
        500: 'catalogue_unavailable',
        503: 'catalogue_unavailable',
        401: 'http_error',
        403: 'http_error',
        302: 'http_error',
      }.entries) {
        final api = PlantLibraryApi(
          client: mockClient(
            (request) async => http.Response(
              '<html>internal diagnostic secret</html>',
              entry.key,
            ),
          ),
        );
        await expectLater(
          api.listPlants(),
          throwsA(
            code(entry.value)
                .having((e) => e.statusCode, 'HTTP status', entry.key)
                .having(
                  (e) => e.toString(),
                  'safe description',
                  isNot(contains('internal diagnostic secret')),
                ),
          ),
        );
      }
    },
  );

  test('arbitrary server error codes are never passed to the UI', () async {
    final api = PlantLibraryApi(
      client: mockClient(
        (request) async => http.Response(
          '{"success":false,"error":{"code":"private details"}}',
          503,
          headers: jsonHeaders,
        ),
      ),
    );
    await expectLater(api.listPlants(), throwsA(code('catalogue_unavailable')));
  });

  test('malformed successful responses never become empty results', () async {
    for (final body in [
      'not json',
      'null',
      '[]',
      '{"success":true}',
      '{"success":false,"error":{"code":"catalogue_unavailable"}}',
    ]) {
      final api = PlantLibraryApi(
        client: mockClient(
          (request) async => http.Response(body, 200, headers: jsonHeaders),
        ),
      );
      await expectLater(api.listPlants(), throwsA(code('invalid_response')));
    }
  });

  test(
    'successful responses require JSON content type and valid UTF-8',
    () async {
      for (final headers in <Map<String, String>>[
        {},
        {'content-type': 'text/html'},
      ]) {
        final api = PlantLibraryApi(
          client: mockClient(
            (request) async =>
                http.Response(jsonEncode(page()), 200, headers: headers),
          ),
        );
        await expectLater(api.listPlants(), throwsA(code('invalid_response')));
      }
      final api = PlantLibraryApi(
        client: mockClient(
          (request) async =>
              http.Response.bytes([0xff], 200, headers: jsonHeaders),
        ),
      );
      await expectLater(api.listPlants(), throwsA(code('invalid_response')));
    },
  );

  test('responses must match the requested page limit and offset', () async {
    for (final json in [page(limit: 1), page(offset: 20)]) {
      final api = PlantLibraryApi(
        client: mockClient(
          (request) async =>
              http.Response(jsonEncode(json), 200, headers: jsonHeaders),
        ),
      );
      await expectLater(api.listPlants(), throwsA(code('invalid_response')));
    }
  });

  test('oversized successful responses are rejected', () async {
    final api = PlantLibraryApi(
      client: mockClient(
        (request) async =>
            http.Response(' ' * (1024 * 1024 + 1), 200, headers: jsonHeaders),
      ),
    );
    await expectLater(api.listPlants(), throwsA(code('invalid_response')));
  });

  test('network failures are safe and are not automatically retried', () async {
    var calls = 0;
    final api = PlantLibraryApi(
      client: mockClient((request) async {
        calls++;
        throw http.ClientException('private diagnostic', request.url);
      }),
    );
    await expectLater(
      api.listPlants(),
      throwsA(
        code('network_error').having(
          (e) => e.toString(),
          'safe description',
          isNot(contains('private diagnostic')),
        ),
      ),
    );
    expect(calls, 1);
  });

  test(
    'timeout returns a safe error and does not automatically retry',
    () async {
      var calls = 0;
      final pending = Completer<http.Response>();
      final api = PlantLibraryApi(
        timeout: const Duration(milliseconds: 10),
        client: mockClient((request) {
          calls++;
          return pending.future;
        }),
      );
      await expectLater(api.listPlants(), throwsA(code('network_timeout')));
      expect(calls, 1);
      pending.complete(
        http.Response(jsonEncode(page()), 200, headers: jsonHeaders),
      );
    },
  );

  test('timeout covers a stalled response body too', () async {
    final body = StreamController<List<int>>();
    final client = MockClient.streaming((request, stream) async {
      await stream.drain<void>();
      return http.StreamedResponse(body.stream, 200, headers: jsonHeaders);
    });
    addTearDown(client.close);
    final api = PlantLibraryApi(
      client: client,
      timeout: const Duration(milliseconds: 10),
    );
    await expectLater(api.listPlants(), throwsA(code('network_timeout')));
    body.add(utf8.encode(jsonEncode(page())));
    await body.close();
  });

  test('invalid HTTP configuration fails before requests', () {
    final client = mockClient(
      (request) async => throw StateError('No requests'),
    );
    for (final url in [
      'http://example.test/functions/',
      'http://127.0.0.1:8000/',
      'https://example.test/functions',
      'https://user:password@example.test/functions/',
      'https://example.test/functions/?secret=value',
    ]) {
      expect(
        () => PlantLibraryApi(client: client, functionsBaseUrl: Uri.parse(url)),
        throwsArgumentError,
      );
    }
    for (final (url, allowed) in [
      ('http://127.0.0.1:8000/', true),
      ('http://127.0.0.1:8001/', false),
      ('http://example.test:8000/', false),
    ]) {
      expect(
        () => PlantLibraryApi(
          client: client,
          functionsBaseUrl: Uri.parse(url),
          allowLocalPreview: true,
        ),
        allowed ? returnsNormally : throwsArgumentError,
      );
    }
    expect(
      () => PlantLibraryApi(client: client, timeout: Duration.zero),
      throwsArgumentError,
    );
  });
}
