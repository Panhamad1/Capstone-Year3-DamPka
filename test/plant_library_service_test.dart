import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/plant_library_state.dart';
import 'package:smart_plant_companion/data/services/plant_library_service.dart';
import 'package:smart_plant_companion/platform/plant_library_api.dart';

// Only synthetic catalogue responses; this harness never opens a network socket.
class PendingRequest {
  PendingRequest(this.body);
  final Map<String, dynamic> body;
  final response = Completer<http.Response>();

  void succeed({String? id, bool available = true}) {
    response.complete(
      http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'plants': id == null
                ? []
                : [
                    {
                      'plant_id': id,
                      'common_name': 'Synthetic $id',
                      'scientific_name': 'Synthetic scientific name',
                      'accepted_name_or_alias': null,
                      'khmer_name': null,
                      'category': 'Other',
                      'difficulty': null,
                      'image': null,
                    },
                  ],
            'catalogue_available': available,
            'total_matches': id == null ? 0 : 1,
            'limit': body['limit'],
            'offset': body['offset'],
            'next_offset': null,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
  }

  void fail([int status = 503]) => response.complete(http.Response('', status));
}

class Harness {
  Harness() {
    client = MockClient((request) async {
      final pending = PendingRequest(
        jsonDecode(request.body) as Map<String, dynamic>,
      );
      requests.add(pending);
      _arrivals.add(pending);
      return pending.response.future;
    });
    service = PlantLibraryService(api: PlantLibraryApi(client: client));
  }

  late final MockClient client;
  late final PlantLibraryService service;
  final requests = <PendingRequest>[];
  final _arrivals = StreamController<PendingRequest>.broadcast(sync: true);

  Future<PendingRequest> nextRequest() => _arrivals.stream.first;

  void dispose() {
    service.dispose();
    client.close();
    unawaited(_arrivals.close());
  }
}

void main() {
  late Harness h;
  setUp(() {
    h = Harness();
  });
  tearDown(() => h.dispose());

  test('starts idle without making HTTP requests', () {
    expect(h.service.state.status, PlantLibraryStatus.idle);
    expect(h.service.state.page, isNull);
    expect(h.service.state.error, isNull);
    expect(h.requests, isEmpty);
  });

  test('publishes loading then results to subscribers', () async {
    final states = <PlantLibraryState>[];
    final resultsReceived = Completer<void>();
    final subscription = h.service.changes.listen((state) {
      states.add(state);
      if (state.status == PlantLibraryStatus.results) {
        resultsReceived.complete();
      }
    });
    addTearDown(subscription.cancel);
    final arrived = h.nextRequest();
    final work = h.service.search(
      query: '  fixture  ',
      category: 'Other',
      difficulty: 'Easy',
    );
    expect(h.service.state.status, PlantLibraryStatus.loading);
    expect(h.service.state.page, isNull);
    (await arrived).succeed(id: 'TEST-001');
    await work;
    await resultsReceived.future;
    expect(h.service.state.page!.plants.single.plantId, 'TEST-001');
    expect(h.service.state.search.query, 'fixture');
    expect(states.map((s) => s.status), [
      PlantLibraryStatus.loading,
      PlantLibraryStatus.results,
    ]);
    expect(h.requests.single.body['offset'], 0);
  });

  test('successful empty catalogue differs from no search matches', () async {
    var arrived = h.nextRequest();
    var work = h.service.search();
    (await arrived).succeed(available: false);
    await work;
    expect(h.service.state.status, PlantLibraryStatus.emptyCatalogue);
    arrived = h.nextRequest();
    work = h.service.search(query: 'unknown');
    (await arrived).succeed();
    await work;
    expect(h.service.state.status, PlantLibraryStatus.noMatches);
    expect(h.service.state.error, isNull);
  });

  test(
    'older success cannot replace newer successful search results',
    () async {
      final oldArrival = h.nextRequest();
      final oldWork = h.service.search(query: 'old');
      final oldRequest = await oldArrival;
      final newArrival = h.nextRequest();
      final newWork = h.service.search(query: 'new');
      (await newArrival).succeed(id: 'TEST-NEW');
      await newWork;
      final confirmed = h.service.state;
      oldRequest.succeed(id: 'TEST-OLD');
      await oldWork;
      expect(identical(h.service.state, confirmed), isTrue);
      expect(h.service.state.search.query, 'new');
      expect(h.service.state.page!.plants.single.plantId, 'TEST-NEW');
    },
  );

  test('older failure cannot overwrite newer success', () async {
    final oldArrival = h.nextRequest();
    final oldWork = h.service.search(query: 'old');
    final old = await oldArrival;
    final newArrival = h.nextRequest();
    final newWork = h.service.search(query: 'new');
    (await newArrival).succeed(id: 'TEST-NEW');
    await newWork;
    old.fail();
    await oldWork;
    expect(h.service.state.status, PlantLibraryStatus.results);
    expect(h.service.state.error, isNull);
  });

  test('older success cannot erase the newer search error', () async {
    final oldArrival = h.nextRequest();
    final oldWork = h.service.search(query: 'old');
    final old = await oldArrival;
    final newArrival = h.nextRequest();
    final newWork = h.service.search(query: 'new');
    (await newArrival).fail(429);
    await newWork;
    old.succeed(id: 'TEST-OLD');
    await oldWork;
    expect(h.service.state.status, PlantLibraryStatus.error);
    expect(h.service.state.search.query, 'new');
    expect(h.service.state.error!.code, 'rate_limited');
    expect(h.service.state.page, isNull);
  });

  test(
    'old completion cannot stop loading for a newer pending request',
    () async {
      final oldArrival = h.nextRequest();
      final oldWork = h.service.search(query: 'old');
      final old = await oldArrival;
      final newArrival = h.nextRequest();
      final newWork = h.service.search(query: 'new');
      final newer = await newArrival;
      old.succeed(id: 'TEST-OLD');
      await oldWork;
      expect(h.service.state.status, PlantLibraryStatus.loading);
      expect(h.service.state.search.query, 'new');
      expect(h.service.state.page, isNull);
      newer.succeed();
      await newWork;
      expect(h.service.state.status, PlantLibraryStatus.noMatches);
    },
  );

  test('filter changes replace old results and start at offset zero', () async {
    var arrived = h.nextRequest();
    var work = h.service.search(query: 'fixture');
    (await arrived).succeed(id: 'TEST-OLD');
    await work;
    arrived = h.nextRequest();
    work = h.service.search(
      query: 'fixture',
      category: 'Other',
      difficulty: 'Hard',
      limit: 5,
    );
    expect(h.service.state.page, isNull);
    expect(h.service.state.error, isNull);
    final request = await arrived;
    expect(request.body, {
      'action': 'list',
      'query': 'fixture',
      'category': 'Other',
      'difficulty': 'Hard',
      'limit': 5,
      'offset': 0,
    });
    request.succeed();
    await work;
  });

  test(
    'retry preserves search and filters and clears the previous error',
    () async {
      var arrived = h.nextRequest();
      var work = h.service.search(
        query: '  fixture  ',
        category: 'Other',
        difficulty: 'Hard',
        limit: 5,
      );
      (await arrived).fail();
      await work;
      expect(h.service.state.error!.code, 'catalogue_unavailable');
      arrived = h.nextRequest();
      work = h.service.retry();
      expect(h.service.state.status, PlantLibraryStatus.loading);
      expect(h.service.state.error, isNull);
      final retry = await arrived;
      expect(retry.body, h.requests.first.body);
      retry.succeed(id: 'TEST-RETRY');
      await work;
      expect(h.service.state.status, PlantLibraryStatus.results);
      expect(h.requests.length, 2);
    },
  );

  test(
    'refresh reloads current selection rather than resetting filters',
    () async {
      var arrived = h.nextRequest();
      var work = h.service.search(query: 'fixture', category: 'Other');
      (await arrived).succeed(id: 'TEST-FIRST');
      await work;
      arrived = h.nextRequest();
      work = h.service.refresh();
      final refresh = await arrived;
      expect(refresh.body, h.requests.first.body);
      refresh.succeed(available: false);
      await work;
      expect(h.service.state.status, PlantLibraryStatus.emptyCatalogue);
      expect(h.service.state.page!.plants, isEmpty);
    },
  );

  test(
    'invalid search supersedes pending valid search without sending HTTP',
    () async {
      final arrived = h.nextRequest();
      final oldWork = h.service.search(query: 'old');
      final old = await arrived;
      await h.service.search(category: 'Invalid category');
      expect(h.service.state.status, PlantLibraryStatus.error);
      expect(h.service.state.error!.code, 'invalid_request');
      old.succeed(id: 'TEST-OLD');
      await oldWork;
      expect(h.service.state.error!.code, 'invalid_request');
      expect(h.service.state.page, isNull);
      expect(h.requests.length, 1);
    },
  );

  test('malformed response becomes error, never empty catalogue', () async {
    final arrived = h.nextRequest();
    final work = h.service.search();
    (await arrived).response.complete(
      http.Response(
        '{"success":true}',
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    await work;
    expect(h.service.state.status, PlantLibraryStatus.error);
    expect(h.service.state.error!.code, 'invalid_response');
    expect(h.service.state.page, isNull);
  });

  test('retry and refresh before any search do not make requests', () async {
    await h.service.retry();
    await h.service.refresh();
    expect(h.service.state.status, PlantLibraryStatus.idle);
    expect(h.requests, isEmpty);
  });

  for (final failure in [false, true]) {
    test(
      'dispose ignores late ${failure ? 'failure' : 'success'} and closes updates',
      () async {
        final arrived = h.nextRequest();
        final work = h.service.search();
        final pending = await arrived;
        final done = Completer<void>();
        final subscription = h.service.changes.listen(
          (_) {},
          onDone: done.complete,
        );
        addTearDown(subscription.cancel);
        h.service.dispose();
        final frozen = h.service.state;
        if (failure) {
          pending.fail();
        } else {
          pending.succeed(id: 'TEST-LATE');
        }
        await work;
        await done.future;
        expect(identical(h.service.state, frozen), isTrue);
        await expectLater(h.service.search(), throwsStateError);
        expect(h.service.retry, throwsStateError);
        expect(h.service.refresh, throwsStateError);
        h.service.dispose();
        expect(h.requests.length, 1);
      },
    );
  }
}
