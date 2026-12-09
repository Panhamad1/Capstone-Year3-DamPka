import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/data/models/garden_setup_draft.dart';
import 'package:smart_plant_companion/data/models/plant_details_preview_data.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';
import 'package:smart_plant_companion/data/services/garden_setup_service.dart';

import '../tool/garden_setup_mock.dart';
import '../tool/library_mock_catalogue.dart';
import '../tool/plant_details_mock.dart';

GardenSetupDraft draft({
  int? days,
  PlantGrowthStage stage = PlantGrowthStage.young,
  String nickname = 'My plant',
  Map<GrowingCondition, String> conditions = const {},
}) => GardenSetupDraft(
  details: mockPlantDetails(PlantSummary.fromJson(libraryMockPlants.first)),
  nickname: nickname,
  startDate: DateTime(2026, 12, 8, 19),
  stage: stage,
  conditions: conditions,
  checkIntervalDays: days,
);

class PendingStore implements GardenSetupStore {
  final reply = Completer<GardenSetupReceipt>();
  int calls = 0;
  @override
  Future<GardenSetupReceipt> save(GardenSetupOperation operation) {
    calls++;
    return reply.future;
  }
}

void main() {
  test('only positive whole custom days are accepted', () {
    for (final text in [
      '',
      '0',
      '-1',
      '1.5',
      '1e3',
      '+2',
      'abc',
      '9999999999999999999999999999999999999999999',
    ]) {
      expect(GardenSetupService.parseInterval(text), isNull, reason: text);
    }
    expect(GardenSetupService.parseInterval(' 12 '), 12);
    expect(GardenSetupService.parseInterval('01'), 1);
  });
  test('draft keeps a date-only immutable snapshot and applicable stages', () {
    final conditions = {GrowingCondition.place: 'Balcony'};
    final data = draft(conditions: conditions);
    conditions[GrowingCondition.place] = 'Changed';
    expect(data.startDate, DateTime(2026, 12, 8));
    expect(data.conditions[GrowingCondition.place], 'Balcony');
    expect(() => data.conditions.clear(), throwsUnsupportedError);
    final service = GardenSetupService(MockGardenSetupStore());
    expect(
      () => service.prepare(draft(stage: PlantGrowthStage.flowerHarvest)),
      throwsArgumentError,
    );
    expect(() => service.prepare(draft(days: 0)), throwsArgumentError);
    expect(
      () => service.prepare(draft(nickname: 'a' * 101)),
      throwsArgumentError,
    );
  });
  test(
    'concurrent save clicks share one request and do not confirm early',
    () async {
      final store = PendingStore();
      final service = GardenSetupService(store);
      final operation = service.prepare(draft());
      final first = service.save(operation);
      final second = service.save(operation);
      expect(identical(first, second), isTrue);
      expect(store.calls, 1);
      store.reply.complete(
        GardenSetupReceipt(entryId: 'mock-1', draft: operation.draft),
      );
      expect((await first).entryId, (await second).entryId);
    },
  );
  test('lost response is reconciled with same operation; separate adds remain independent', () async {
    final store = MockGardenSetupStore()
      ..outcome = MockGardenSaveOutcome.lostResponse;
    final service = GardenSetupService(store);
    final first = service.prepare(draft(days: 3));
    await expectLater(
      service.save(first),
      throwsA(isA<GardenSetupException>()),
    );
    expect(store.entries, hasLength(1));
    final receipt = await service.save(first);
    expect(store.entries, hasLength(1));
    expect(receipt.draft.checkIntervalDays, 3);
    store.outcome = MockGardenSaveOutcome.success;
    final second = await service.save(service.prepare(draft(days: 7)));
    expect(second.entryId, isNot(receipt.entryId));
    expect(receipt.draft.checkIntervalDays, 3);
    expect(store.entries, hasLength(2));
  });
  for (final outcome in [
    MockGardenSaveOutcome.failure,
    MockGardenSaveOutcome.expired,
  ]) {
    test(
      '$outcome does not create an entry and retry preserves input',
      () async {
        final store = MockGardenSetupStore()..outcome = outcome;
        final service = GardenSetupService(store);
        final operation = service.prepare(
          draft(conditions: {GrowingCondition.sunlight: 'Observed light'}),
        );
        await expectLater(
          service.save(operation),
          throwsA(isA<GardenSetupException>()),
        );
        expect(store.entries, isEmpty);
        store.outcome = MockGardenSaveOutcome.success;
        final receipt = await service.save(operation);
        expect(
          receipt.draft.conditions[GrowingCondition.sunlight],
          'Observed light',
        );
        expect(receipt.draft.checkIntervalDays, isNull);
      },
    );
  }
}
