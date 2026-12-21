import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/plant_library_state.dart';
import 'package:smart_plant_companion/data/services/plant_library_service.dart';
import 'package:smart_plant_companion/platform/plant_library_api.dart';

void main() {
  test('paging keeps filters, retries the failed page, supports previous and resets on refresh/search', () async {
    final requests = <Map<String, dynamic>>[];
    var failNext = true;
    final client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      requests.add(body);
      if (body['offset'] == 1 && failNext) {
        failNext = false;
        return http.Response('', 503);
      }
      final id = body['offset'] == 0 ? 'A' : 'B';
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'plants': [
              {
                'plant_id': id,
                'common_name': 'Synthetic $id',
                'scientific_name': 'Synthetic species',
                'accepted_name_or_alias': null,
                'khmer_name': null,
                'category': 'Other',
                'difficulty': null,
                'image': null,
              },
            ],
            'catalogue_available': true,
            'total_matches': 2,
            'limit': 1,
            'offset': body['offset'],
            'next_offset': body['offset'] == 0 ? 1 : null,
          },
        }),
        200,
        headers: {'content-type':'application/json'},
      );
    });
    final service = PlantLibraryService(api: PlantLibraryApi(client: client));
    addTearDown(service.dispose);
    addTearDown(client.close);
    await service.search(query: 'Synthetic', category: 'Other', limit: 1);
    expect(service.state.status,PlantLibraryStatus.results);
    await service.nextPage();
    expect(service.state.status, PlantLibraryStatus.error);
    await service.retry();
    expect(service.state.page!.plants.single.plantId, 'B');
    await service.nextPage();
    expect(requests.length, 3);
    await service.previousPage();
    expect(service.state.page!.plants.single.plantId, 'A');
    await service.nextPage();
    await service.refresh();
    expect(service.state.page!.offset, 0);
    expect(requests.map((r) => r['offset']), [0, 1, 1, 0, 1, 0]);
    expect(
      requests.every(
        (r) => r['query'] == 'Synthetic' && r['category'] == 'Other',
      ),
      isTrue,
    );
    await service.search(limit: 1);
    expect(requests.last['offset'], 0);
  });
}
