import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/data/models/care_tracker_data.dart';
import 'package:smart_plant_companion/data/models/garden_setup_draft.dart';
import 'package:smart_plant_companion/data/models/my_garden_state.dart';
import 'package:smart_plant_companion/data/models/plant_details_preview_data.dart';
import 'package:smart_plant_companion/data/services/care_tracker_service.dart';

import 'my_garden_service_test.dart' show gardenEntry;

final trackerNow = DateTime(2026, 12, 9, 12);
CareTrackerService trackerService({
  Future<CareWriteOutcome> Function()? outcome,
}) => CareTrackerService(now: () => trackerNow, writeOutcome: outcome);

void main() {
  test('home projection counts custom and fertilizer reminders and preserves an existing latest check', () async {
    final service = trackerService();
    addTearDown(service.dispose);
    final entry = gardenEntry(last: DateTime(2026, 12, 8));
    service.open(entry);
    await service.save(
      service.record(
        entry.id,
        CareRecordKind.observation,
        occurredAt: DateTime(2026, 12, 6),
        moisture: MoistureObservation.moist,
      ),
    );
    expect(service.read(entry.id).entry.lastCheckedOn, DateTime(2026, 12, 8));
    await service.save(
      service.saveTask(
        entry.id,
        kind: CareTaskKind.custom,
        title: 'My task',
        intervalDays: 4,
      ),
    );
    await service.save(
      service.saveTask(
        entry.id,
        kind: CareTaskKind.fertilizer,
        intervalDays: 4,
      ),
    );
    final home = MyGardenState(
      status: MyGardenStatus.ready,
      today: trackerNow,
      entries: service.project([entry]),
    );
    expect(home.count(GardenCheckDue.today), 2);
    expect(home.count(GardenCheckDue.upcoming), 1);
    expect(home.entries.single.nextReminder!.kind, GardenReminderKind.custom);
  });
  test('new entry has no fabricated logs, checklist, milestones or fertilizer schedule', () {
    final service = trackerService();
    addTearDown(service.dispose);
    final data = service.open(gardenEntry());
    expect(data.records, isEmpty);
    expect(data.items, isEmpty);
    expect(data.task('fertilizer'), isNull);
    expect(data.note, isEmpty);
    expect(() => data.tasks.clear(), throwsUnsupportedError);
  });
  test('observation and watering are independent; backdated observations do not move the latest check backwards', () async {
    final service = trackerService();
    addTearDown(service.dispose);
    service.open(gardenEntry());
    final before = service
        .read('entry-a')
        .nextDue(service.read('entry-a').task('check')!);
    await service.save(
      service.record('entry-a', CareRecordKind.watered, occurredAt: trackerNow),
    );
    var data = service.read('entry-a');
    expect(data.records.single.kind, CareRecordKind.watered);
    expect(data.nextDue(data.task('check')!), before);
    await service.save(
      service.record(
        'entry-a',
        CareRecordKind.observation,
        occurredAt: trackerNow,
        moisture: MoistureObservation.dry,
      ),
    );
    data = service.read('entry-a');
    expect(data.records, hasLength(2));
    expect(data.nextDue(data.task('check')!), DateTime(2026, 12, 12));
    await service.save(
      service.record(
        'entry-a',
        CareRecordKind.observation,
        occurredAt: DateTime(2026, 12, 6),
        moisture: MoistureObservation.wet,
      ),
    );
    expect(service.read('entry-a').entry.lastCheckedOn, trackerNow);
    expect(
      service
          .read('entry-a')
          .records
          .where((r) => r.kind == CareRecordKind.watered),
      hasLength(1),
    );
  });
  test('fertilizer recording does not enable reminders; explicit personal reminder is separate', () async {
    final service = trackerService();
    addTearDown(service.dispose);
    service.open(gardenEntry());
    await service.save(
      service.record(
        'entry-a',
        CareRecordKind.fertilized,
        occurredAt: trackerNow,
      ),
    );
    expect(service.read('entry-a').task('fertilizer'), isNull);
    await service.save(
      service.saveTask(
        'entry-a',
        kind: CareTaskKind.fertilizer,
        intervalDays: 7,
      ),
    );
    final data = service.read('entry-a');
    expect(data.nextDue(data.task('fertilizer')!), DateTime(2026, 12, 16));
  });
  test('same catalogue plant entries keep notes, items, tasks and settings isolated', () async {
    final service = trackerService();
    addTearDown(service.dispose);
    service.open(gardenEntry(id: 'a'));
    service.open(gardenEntry(id: 'b'));
    await service.save(service.note('a', 'Only entry A'));
    await service.save(
      service.saveItem(
        'a',
        kind: CareItemKind.checklist,
        text: 'My step',
        completedOn: trackerNow,
      ),
    );
    await service.save(
      service.saveItem(
        'a',
        kind: CareItemKind.milestone,
        text: 'Observed progress',
      ),
    );
    final b = service.read('b');
    expect(b.note, isEmpty);
    expect(b.items, isEmpty);
    expect(
      b.draft.details.plant.plantId,
      service.read('a').draft.details.plant.plantId,
    );
    final a = service.read('a');
    expect(
      a.itemsOf(CareItemKind.checklist).single.completedOn,
      DateTime(2026, 12, 9),
    );
    expect(a.itemsOf(CareItemKind.milestone).single.completedOn, isNull);
  });
  test('plan draft is independent, task removal detaches historical links and preserves logs', () async {
    final service = trackerService();
    addTearDown(service.dispose);
    service.open(gardenEntry());
    final task = const PersonalCareTask(
      id: 'personal',
      kind: CareTaskKind.custom,
      title: 'My task',
      intervalDays: 2,
    );
    var data = service.read('entry-a');
    final change = service.plan(data.id, [
      ...data.tasks,
      task,
    ], expectedRevision: data.revision);
    expect(service.read(data.id).task('personal'), isNull);
    await service.save(change);
    await service.save(
      service.record(
        data.id,
        CareRecordKind.taskDone,
        occurredAt: trackerNow,
        taskId: 'personal',
      ),
    );
    data = service.read(data.id);
    expect(data.nextDue(data.task('personal')!), DateTime(2026, 12, 11));
    await service.save(
      service.plan(
        data.id,
        data.tasks.where((t) => t.id != 'personal').toList(),
        expectedRevision: data.revision,
      ),
    );
    data = service.read(data.id);
    expect(data.task('personal'), isNull);
    expect(data.records, hasLength(1));
    expect(data.records.single.taskId, isNull);
  });
  test('stage/condition edits preserve intervals and core instructions; unsupported stages rejected', () async {
    final service = trackerService();
    addTearDown(service.dispose);
    service.open(gardenEntry());
    await service.save(
      service.saveTask(
        'entry-a',
        taskId: 'check',
        kind: CareTaskKind.check,
        instructions: 'My observation note',
        intervalDays: 3,
      ),
    );
    await service.save(
      service.settings(
        'entry-a',
        stage: PlantGrowthStage.active,
        conditions: {GrowingCondition.place: 'Window'},
        checkDays: 3,
        fertilizerDays: null,
      ),
    );
    final data = service.read('entry-a');
    expect(data.task('check')!.instructions, 'My observation note');
    expect(data.draft.checkIntervalDays, 3);
    expect(data.task('fertilizer'), isNull);
    expect(
      () => service.settings(
        data.id,
        stage: PlantGrowthStage.flowerHarvest,
        conditions: {},
        checkDays: 3,
        fertilizerDays: null,
      ),
      throwsArgumentError,
    );
  });
  test('invalid dates, empty task/item text, excessive input and invalid intervals are rejected', () {
    final service = trackerService();
    addTearDown(service.dispose);
    service.open(gardenEntry());
    expect(
      () => service.record(
        'entry-a',
        CareRecordKind.watered,
        occurredAt: trackerNow.add(const Duration(minutes: 1)),
      ),
      throwsArgumentError,
    );
    expect(
      () => service.record(
        'entry-a',
        CareRecordKind.observation,
        occurredAt: trackerNow,
      ),
      throwsArgumentError,
    );
    expect(
      () => service.record(
        'entry-a',
        CareRecordKind.watered,
        occurredAt: DateTime(2026, 12, 1),
      ),
      throwsArgumentError,
    );
    expect(
      () => service.saveItem('entry-a', kind: CareItemKind.checklist, text: ''),
      throwsArgumentError,
    );
    expect(() => service.note('entry-a', 'x' * 4001), throwsArgumentError);
    expect(
      () => service.saveTask(
        'entry-a',
        kind: CareTaskKind.custom,
        title: '',
        intervalDays: 1,
      ),
      throwsArgumentError,
    );
    expect(
      () => service.saveTask(
        'entry-a',
        kind: CareTaskKind.custom,
        title: 'Task',
        intervalDays: 0,
      ),
      throwsArgumentError,
    );
  });
  test(
    'failed save does not mutate; retry of lost response never duplicates logs',
    () async {
      var outcome = CareWriteOutcome.failure;
      final service = trackerService(outcome: () async => outcome);
      addTearDown(service.dispose);
      service.open(gardenEntry());
      final change = service.record(
        'entry-a',
        CareRecordKind.observation,
        occurredAt: trackerNow,
        moisture: MoistureObservation.moist,
      );
      await expectLater(
        service.save(change),
        throwsA(isA<CareTrackerException>()),
      );
      expect(service.read('entry-a').records, isEmpty);
      outcome = CareWriteOutcome.lostResponse;
      await expectLater(
        service.save(change),
        throwsA(isA<CareTrackerException>()),
      );
      expect(service.read('entry-a').records, hasLength(1));
      await service.save(change);
      await service.save(change);
      expect(service.read('entry-a').records, hasLength(1));
    },
  );
  test('double submit shares an in-flight save; stale revision cannot overwrite newer edits', () async {
    final reply = Completer<CareWriteOutcome>();
    var requests = 0;
    final service = trackerService(
      outcome: () {
        requests++;
        return reply.future;
      },
    );
    addTearDown(service.dispose);
    service.open(gardenEntry());
    final first = service.note('entry-a', 'First');
    final stale = service.note('entry-a', 'Stale');
    final a = service.save(first);
    final b = service.save(first);
    expect(identical(a, b), isTrue);
    expect(requests, 1);
    reply.complete(CareWriteOutcome.success);
    await a;
    await b;
    await expectLater(
      service.save(stale),
      throwsA(
        isA<CareTrackerException>().having(
          (e) => e.failure,
          'failure',
          CareFailure.conflict,
        ),
      ),
    );
    expect(service.read('entry-a').note, 'First');
  });
  for (final access in [
    CareTrackerAccess.expired,
    CareTrackerAccess.forbidden,
  ]) {
    test('$access blocks reads, projections and pending writes', () async {
      final reply = Completer<CareWriteOutcome>();
      final service = trackerService(outcome: () => reply.future);
      addTearDown(service.dispose);
      service.open(gardenEntry());
      final pending = service.save(service.note('entry-a', 'Private'));
      service.setAccess(access);
      reply.complete(CareWriteOutcome.success);
      await expectLater(pending, throwsA(isA<CareTrackerException>()));
      expect(
        () => service.read('entry-a'),
        throwsA(isA<CareTrackerException>()),
      );
      expect(
        () => service.project([gardenEntry()]),
        throwsA(isA<CareTrackerException>()),
      );
      service.setAccess(CareTrackerAccess.active);
      expect(service.read('entry-a').note, isEmpty);
    });
  }
  test('stop preserves history and disables due dates; delete removes only the selected entry', () async {
    final service = trackerService();
    addTearDown(service.dispose);
    final a = gardenEntry(id: 'a'), b = gardenEntry(id: 'b');
    service.open(a);
    service.open(b);
    await service.save(service.note('a', 'Keep history'));
    await service.save(
      service.record('a', CareRecordKind.watered, occurredAt: trackerNow),
    );
    await service.save(service.stop('a'));
    final stopped = service.read('a');
    expect(stopped.entry.active, isFalse);
    expect(stopped.note, 'Keep history');
    expect(stopped.records, hasLength(1));
    expect(stopped.nextDue(stopped.task('check')!), isNull);
    await service.save(service.delete('a'));
    expect(() => service.read('a'), throwsA(isA<CareTrackerException>()));
    expect(service.project([a, b]).map((e) => e.id), ['b']);
    expect(service.read('b').records, isEmpty);
  });
}
