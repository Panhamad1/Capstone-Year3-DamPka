import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/data/models/garden_setup_draft.dart';
import 'package:smart_plant_companion/data/models/my_garden_state.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';
import 'package:smart_plant_companion/data/services/garden_setup_service.dart';
import 'package:smart_plant_companion/data/services/my_garden_service.dart';

import '../tool/garden_setup_mock.dart';
import '../tool/library_mock_catalogue.dart';
import '../tool/my_garden_mock.dart';
import '../tool/plant_details_mock.dart';

MyGardenEntry gardenEntry({
  String id = 'entry-a',
  int? days = 3,
  DateTime? start,
  DateTime? last,
  bool active = true,
  String nickname = 'Personal plant',
}) => MyGardenEntry(
  receipt: GardenSetupReceipt(
    entryId: id,
    draft: GardenSetupDraft(
      details: mockPlantDetails(PlantSummary.fromJson(libraryMockPlants.first)),
      nickname: nickname,
      startDate: start ?? DateTime(2026, 12, 5),
      stage: mockPlantDetails(PlantSummary.fromJson(libraryMockPlants.first))
          .applicableStages
          .first,
      conditions: const {},
      checkIntervalDays: days,
    ),
  ),
  lastCheckedOn: last,
  active: active,
);

class ControlledGardenSource implements MyGardenSource {
  final requests = <Completer<List<MyGardenEntry>>>[];
  @override
  Future<List<MyGardenEntry>> load() {
    final request = Completer<List<MyGardenEntry>>();
    requests.add(request);
    return request.future;
  }
}

void main() {
  test('personal checks use start/last check date, remain overdue and cross month/leap boundaries', () {
    final entry = gardenEntry();
    expect(entry.nextCheckOn, DateTime(2026, 12, 8));
    expect(entry.dueOn(DateTime(2026, 12, 7, 23, 59)), GardenCheckDue.upcoming);
    expect(entry.dueOn(DateTime(2026, 12, 8, 23, 59)), GardenCheckDue.today);
    expect(entry.dueOn(DateTime(2026, 12, 20)), GardenCheckDue.overdue);
    expect(
      gardenEntry(last: DateTime(2026, 12, 7, 18)).nextCheckOn,
      DateTime(2026, 12, 10),
    );
    expect(
      gardenEntry(start: DateTime(2024, 2, 28), days: 1).nextCheckOn,
      DateTime(2024, 2, 29),
    );
    expect(
      gardenEntry(start: DateTime(2026, 12, 31), days: 1).nextCheckOn,
      DateTime(2027, 1, 1),
    );
    expect(gardenAddDays(DateTime(2026, 3, 8), 1), DateTime(2026, 3, 9));
    expect(() => gardenEntry(last: DateTime(2026, 12, 1)), throwsArgumentError);
  });
  test('Off and stopped entries never contribute checks; same plant entries are independent', () {
    final first = gardenEntry(id: 'one');
    final second = gardenEntry(id: 'two', days: 7);
    final off = gardenEntry(id: 'off', days: null);
    final stopped = gardenEntry(id: 'stopped', active: false);
    final state = MyGardenState(
      status: MyGardenStatus.ready,
      today: DateTime(2026, 12, 8),
      entries: [first, second, off, stopped],
    );
    expect(
      first.draft.details.plant.plantId,
      second.draft.details.plant.plantId,
    );
    expect(state.count(GardenCheckDue.today), 1);
    expect(state.count(GardenCheckDue.upcoming), 1);
    expect(state.count(GardenCheckDue.off), 2);
    expect(stopped.nextCheckOn, isNull);
    expect(off.nextCheckOn, isNull);
    expect(() => state.entries.clear(), throwsUnsupportedError);
  });
  test('only a successful zero-entry response is empty', () async {
    final source = ControlledGardenSource();
    final service = MyGardenService(
      source: source,
      now: () => DateTime(2026, 12, 8),
    );
    addTearDown(service.dispose);
    expect(service.state.isEmpty, isFalse);
    final load = service.load();
    expect(service.state.status, MyGardenStatus.loading);
    source.requests.single.complete([]);
    await load;
    expect(service.state.isEmpty, isTrue);
    final retry = service.load();
    source.requests.last.completeError(StateError('synthetic failure'));
    await retry;
    expect(service.state.status, MyGardenStatus.error);
    expect(service.state.isEmpty, isFalse);
  });
  for (final failure in MyGardenReadFailure.values) {
    test('$failure clears previously displayed entries', () async {
      final source = ControlledGardenSource();
      final service = MyGardenService(source: source);
      addTearDown(service.dispose);
      final first = service.load();
      source.requests.last.complete([gardenEntry()]);
      await first;
      expect(service.state.entries, hasLength(1));
      final retry = service.load();
      expect(service.state.entries, isEmpty);
      source.requests.last.completeError(MyGardenReadException(failure));
      await retry;
      expect(service.state.status, switch (failure) {
        MyGardenReadFailure.unavailable => MyGardenStatus.error,
        MyGardenReadFailure.sessionRequired => MyGardenStatus.sessionRequired,
        MyGardenReadFailure.forbidden => MyGardenStatus.forbidden,
      });
      expect(service.state.entries, isEmpty);
      expect(service.state.isEmpty, isFalse);
    });
  }
  for (final oldFails in [false, true]) {
    test(
      'older ${oldFails ? 'error' : 'success'} cannot replace newer load',
      () async {
        final source = ControlledGardenSource();
        final service = MyGardenService(source: source);
        addTearDown(service.dispose);
        final old = service.load();
        final current = service.load();
        source.requests[1].complete([gardenEntry(id: 'current')]);
        await current;
        if (oldFails) {
          source.requests[0].completeError(StateError('old'));
        } else {
          source.requests[0].complete([gardenEntry(id: 'old')]);
        }
        await old;
        expect(service.state.entries.single.id, 'current');
      },
    );
  }
  test('session lock and disposal ignore late private replies', () async {
    final source = ControlledGardenSource();
    final service = MyGardenService(source: source);
    final pending = service.load();
    service.lock();
    source.requests.last.complete([gardenEntry()]);
    await pending;
    expect(service.state.status, MyGardenStatus.sessionRequired);
    expect(service.state.entries, isEmpty);
    final another = service.load();
    service.dispose();
    source.requests.last.complete([gardenEntry()]);
    await another;
    expect(service.state.entries, isEmpty);
    await expectLater(service.load(), throwsStateError);
  });
  test(
    'duplicate entry IDs fail safely; refresh recomputes a new calendar day',
    () async {
      var now = DateTime(2026, 12, 7, 23, 59);
      final source = ControlledGardenSource();
      final service = MyGardenService(source: source, now: () => now);
      addTearDown(service.dispose);
      final first = service.load();
      source.requests.last.complete([gardenEntry()]);
      await first;
      expect(service.state.count(GardenCheckDue.upcoming), 1);
      now = DateTime(2026, 12, 8, 0, 1);
      final next = service.load();
      source.requests.last.complete([gardenEntry()]);
      await next;
      expect(service.state.count(GardenCheckDue.today), 1);
      final bad = service.load();
      source.requests.last.complete([gardenEntry(), gardenEntry()]);
      await bad;
      expect(service.state.status, MyGardenStatus.error);
      expect(service.state.entries, isEmpty);
    },
  );
  test(
    'sample/empty/error scenarios preserve entries created by the add flow',
    () async {
      final store = MockGardenSetupStore();
      final source = MockMyGardenSource(
        store,
        now: () => DateTime(2026, 12, 8),
      );
      addTearDown(source.dispose);
      final writer = GardenSetupService(store);
      final receipt = await writer.save(writer.prepare(gardenEntry().draft));
      source.select(MockGardenView.samples);
      final samples = await source.load();
      expect(samples.map((e) => e.draft.details.plant.plantId), [
        'PLANT-030',
        'PLANT-006',
      ]);
      expect(samples.first.dueOn(DateTime(2026, 12, 8)), GardenCheckDue.today);
      source.select(MockGardenView.empty);
      expect(await source.load(), isEmpty);
      expect(store.entries.single.entryId, receipt.entryId);
      source.select(MockGardenView.saved);
      expect((await source.load()).single.id, receipt.entryId);
    },
  );
}
