import 'dart:async';

import '../models/care_tracker_data.dart';
import '../models/garden_setup_draft.dart';
import '../models/my_garden_state.dart';
import '../models/plant_details_preview_data.dart';

/// In-memory tracker for the approved preview milestone. No HTTP, credentials,
/// storage or backend mutation contract. Real authorization is a later adapter.
class CareTrackerService {
  CareTrackerService({DateTime Function()? now, this.writeOutcome})
    : _now = now ?? DateTime.now;
  final DateTime Function() _now;
  final Future<CareWriteOutcome> Function()? writeOutcome;
  final _data = <String, CareTrackerData>{};
  final _deleted = <String>{};
  final _applied = <String>{};
  final _pending = <String, Future<void>>{};
  final _changes = StreamController<void>.broadcast();
  CareTrackerAccess _access = CareTrackerAccess.active;
  bool _disposed = false;
  int _sequence = 0;
  Stream<void> get changes => _changes.stream;
  CareTrackerAccess get access => _access;
  DateTime get now => _now();
  void setAccess(CareTrackerAccess value) {
    if (_disposed) return;
    _access = value;
    _changes.add(null);
  }

  void _guard() {
    if (_disposed) throw StateError('Tracker disposed');
    if (_access != CareTrackerAccess.active) {
      throw CareTrackerException(
        _access == CareTrackerAccess.expired
            ? CareFailure.expired
            : CareFailure.forbidden,
      );
    }
  }

  CareTrackerData open(MyGardenEntry entry) {
    _guard();
    if (_deleted.contains(entry.id)) {
      throw const CareTrackerException(CareFailure.missing);
    }
    return _data.putIfAbsent(entry.id, () => CareTrackerData.fromEntry(entry));
  }

  CareTrackerData read(String entryId) {
    _guard();
    final data = _data[entryId];
    if (data == null || _deleted.contains(entryId)) {
      throw const CareTrackerException(CareFailure.missing);
    }
    return data;
  }

  /// Overlays only matching local entry IDs. The catalogue and other entries
  /// remain unchanged; sample and user-created entry IDs are separate.
  List<MyGardenEntry> project(List<MyGardenEntry> entries) {
    _guard();
    return [
      for (final entry in entries)
        if (!_deleted.contains(entry.id))
          _data[entry.id] == null ? entry : _summary(_data[entry.id]!),
    ];
  }

  void refresh() {
    if (!_disposed) _changes.add(null);
  }

  MyGardenEntry _summary(CareTrackerData data) => MyGardenEntry(
    receipt: data.entry.receipt,
    lastCheckedOn: data.entry.lastCheckedOn,
    active: data.entry.active,
    extraReminders: [
      for (final task in data.tasks.where((t) => t.kind != CareTaskKind.check))
        if (data.nextDue(task) != null)
          GardenReminder(
            kind: task.kind == CareTaskKind.fertilizer
                ? GardenReminderKind.fertilizer
                : GardenReminderKind.custom,
            title: task.title,
            dueOn: data.nextDue(task)!,
          ),
    ],
  );

  CareChange _prepare(String id, CareTrackerData? next) {
    final current = read(id);
    return CareChange(
      id: 'care-change-${++_sequence}',
      entryId: id,
      expectedRevision: current.revision,
      next: next,
    );
  }

  CareChange note(String id, String text) {
    if (text.runes.length > 4000) throw ArgumentError('Note too long');
    return _prepare(id, read(id).copy(note: text.trim()));
  }

  CareChange record(
    String id,
    CareRecordKind kind, {
    required DateTime occurredAt,
    String note = '',
    MoistureObservation? moisture,
    String? taskId,
  }) {
    final data = read(id);
    if (occurredAt.isAfter(now) ||
        gardenDay(occurredAt).isBefore(data.draft.startDate) ||
        note.runes.length > 2000 ||
        (kind == CareRecordKind.observation) != (moisture != null)) {
      throw ArgumentError('Invalid care record');
    }
    if (kind == CareRecordKind.taskDone &&
        (taskId == null || data.task(taskId)?.kind != CareTaskKind.custom)) {
      throw ArgumentError('Invalid custom task');
    }
    final record = CareRecord(
      id: 'care-record-${++_sequence}',
      kind: kind,
      occurredAt: occurredAt,
      note: note.trim(),
      moisture: moisture,
      taskId: taskId,
    );
    final records = [...data.records, record]
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    var next = data.copy(records: records);
    var lastCheck = data.entry.lastCheckedOn;
    for (final observation in records.where(
      (r) => r.kind == CareRecordKind.observation,
    )) {
      if (lastCheck == null || observation.occurredAt.isAfter(lastCheck)) {
        lastCheck = observation.occurredAt;
      }
    }
    next = next.copy(
      entry: MyGardenEntry(
        receipt: data.entry.receipt,
        lastCheckedOn: lastCheck,
        active: data.entry.active,
      ),
    );
    return _prepare(id, next);
  }

  CareChange saveTask(
    String id, {
    String? taskId,
    required CareTaskKind kind,
    String title = '',
    String instructions = '',
    int? intervalDays,
  }) {
    final data = read(id);
    _interval(intervalDays, data.draft.startDate);
    if (title.trim().isEmpty && kind == CareTaskKind.custom ||
        title.runes.length > 100 ||
        instructions.runes.length > 2000) {
      throw ArgumentError('Invalid task');
    }
    final key =
        taskId ??
        (kind == CareTaskKind.custom
            ? 'task-${++_sequence}'
            : kind == CareTaskKind.check
            ? 'check'
            : 'fertilizer');
    if (taskId != null && data.task(taskId) == null) {
      throw ArgumentError('Task missing');
    }
    if (taskId != null && data.task(taskId)!.kind != kind) {
      throw ArgumentError('Task kind cannot change');
    }
    final task = PersonalCareTask(
      id: key,
      kind: kind,
      title: title.trim(),
      instructions: instructions.trim(),
      intervalDays: intervalDays,
    );
    final tasks = [...data.tasks.where((t) => t.id != key), task];
    final check = tasks.where((t) => t.kind == CareTaskKind.check).firstOrNull;
    return _prepare(
      id,
      data.copy(
        tasks: tasks,
        entry: _entry(data, checkDays: check?.intervalDays),
      ),
    );
  }

  CareChange removeTask(String id, String taskId) {
    final data = read(id);
    if (data.task(taskId) == null) throw ArgumentError('Task missing');
    final tasks = data.tasks.where((t) => t.id != taskId).toList();
    final records = [
      for (final r in data.records)
        CareRecord(
          id: r.id,
          kind: r.kind,
          occurredAt: r.occurredAt,
          note: r.note,
          moisture: r.moisture,
          taskId: r.taskId == taskId ? null : r.taskId,
        ),
    ];
    return _prepare(
      id,
      data.copy(
        tasks: tasks,
        records: records,
        entry: _entry(
          data,
          checkDays: tasks
              .where((t) => t.kind == CareTaskKind.check)
              .firstOrNull
              ?.intervalDays,
        ),
      ),
    );
  }

  CareChange saveItem(
    String id, {
    String? itemId,
    required CareItemKind kind,
    required String text,
    DateTime? completedOn,
  }) {
    final data = read(id);
    if (text.trim().isEmpty ||
        text.runes.length > 300 ||
        completedOn != null &&
            (gardenDay(completedOn).isAfter(gardenDay(now)) ||
                gardenDay(completedOn).isBefore(data.draft.startDate))) {
      throw ArgumentError('Invalid plan item');
    }
    if (itemId != null && !data.items.any((i) => i.id == itemId)) {
      throw ArgumentError('Item missing');
    }
    final item = PersonalPlanItem(
      id: itemId ?? 'item-${++_sequence}',
      kind: kind,
      text: text.trim(),
      completedOn: completedOn == null ? null : gardenDay(completedOn),
    );
    return _prepare(
      id,
      data.copy(items: [...data.items.where((i) => i.id != item.id), item]),
    );
  }

  CareChange settings(
    String id, {
    required PlantGrowthStage? stage,
    required Map<GrowingCondition, String> conditions,
    required int? checkDays,
    required int? fertilizerDays,
  }) {
    final data = read(id);
    if ((stage != null &&
            !data.draft.details.applicableStages.contains(stage)) ||
        conditions.values.any((v) => v.runes.length > 200)) {
      throw ArgumentError('Invalid settings');
    }
    _interval(checkDays, data.draft.startDate);
    _interval(fertilizerDays, data.draft.startDate);
    final tasks = [
      ...data.tasks.where((t) => t.kind == CareTaskKind.custom),
      PersonalCareTask(
        id: 'check',
        kind: CareTaskKind.check,
        title: data.task('check')?.title ?? '',
        instructions: data.task('check')?.instructions ?? '',
        intervalDays: checkDays,
      ),
      if (fertilizerDays != null || data.task('fertilizer') != null)
        PersonalCareTask(
          id: 'fertilizer',
          kind: CareTaskKind.fertilizer,
          title: data.task('fertilizer')?.title ?? '',
          instructions: data.task('fertilizer')?.instructions ?? '',
          intervalDays: fertilizerDays,
        ),
    ];
    return _prepare(
      id,
      data.copy(
        tasks: tasks,
        entry: _entry(
          data,
          checkDays: checkDays,
          stage: stage,
          conditions: conditions,
        ),
      ),
    );
  }

  MyGardenEntry _entry(
    CareTrackerData data, {
    required int? checkDays,
    PlantGrowthStage? stage,
    Map<GrowingCondition, String>? conditions,
    bool? active,
  }) => MyGardenEntry(
    receipt: GardenSetupReceipt(
      entryId: data.id,
      draft: GardenSetupDraft(
        details: data.draft.details,
        nickname: data.draft.nickname,
        startDate: data.draft.startDate,
        stage: stage ?? data.draft.stage,
        conditions: conditions ?? data.draft.conditions,
        checkIntervalDays: checkDays,
      ),
    ),
    lastCheckedOn: data.entry.lastCheckedOn,
    active: active ?? data.entry.active,
  );
  void _interval(int? days, DateTime start) {
    if (days != null) {
      if (days <= 0) throw ArgumentError('Invalid interval');
      gardenAddDays(start, days);
    }
  }

  CareChange stop(String id) {
    final data = read(id);
    return _prepare(
      id,
      data.copy(
        entry: _entry(
          data,
          checkDays: data.draft.checkIntervalDays,
          active: false,
        ),
      ),
    );
  }

  CareChange delete(String id) => _prepare(id, null);

  String newLocalId(String prefix) => '$prefix-${++_sequence}';
  CareChange plan(
    String id,
    List<PersonalCareTask> tasks, {
    required int expectedRevision,
  }) {
    final data = read(id);
    if (tasks.map((t) => t.id).toSet().length != tasks.length) {
      throw ArgumentError('Duplicate task IDs');
    }
    for (final task in tasks) {
      _interval(task.intervalDays, data.draft.startDate);
      if (task.id.isEmpty ||
          task.title.runes.length > 100 ||
          task.instructions.runes.length > 2000 ||
          (task.kind == CareTaskKind.check && task.id != 'check') ||
          (task.kind == CareTaskKind.fertilizer && task.id != 'fertilizer') ||
          (task.kind == CareTaskKind.custom &&
              const ['check', 'fertilizer'].contains(task.id))) {
        throw ArgumentError('Invalid personal task');
      }
      if (task.kind == CareTaskKind.custom && task.title.trim().isEmpty) {
        throw ArgumentError('Task name required');
      }
    }
    final ids = tasks.map((t) => t.id).toSet();
    final records = [
      for (final r in data.records)
        CareRecord(
          id: r.id,
          kind: r.kind,
          occurredAt: r.occurredAt,
          note: r.note,
          moisture: r.moisture,
          taskId: ids.contains(r.taskId) ? r.taskId : null,
        ),
    ];
    final candidate = data.copy(
      tasks: tasks,
      records: records,
      entry: _entry(
        data,
        checkDays: tasks
            .where((t) => t.kind == CareTaskKind.check)
            .firstOrNull
            ?.intervalDays,
      ),
    );
    return CareChange(
      id: newLocalId('care-change'),
      entryId: id,
      expectedRevision: expectedRevision,
      next: candidate,
    );
  }

  Future<void> save(CareChange change) {
    _guard();
    if (_applied.contains(change.id)) return Future.value();
    if (change.next != null && change.next!.id != change.entryId) {
      throw ArgumentError('Entry identity mismatch');
    }
    return _pending.putIfAbsent(change.id, () async {
      try {
        final outcome = await Future.sync(
          () => writeOutcome?.call() ?? Future.value(CareWriteOutcome.success),
        );
        _guard();
        if (outcome == CareWriteOutcome.expired ||
            outcome == CareWriteOutcome.forbidden) {
          setAccess(
            outcome == CareWriteOutcome.expired
                ? CareTrackerAccess.expired
                : CareTrackerAccess.forbidden,
          );
          _guard();
        }
        if (outcome == CareWriteOutcome.failure) {
          throw const CareTrackerException(CareFailure.unconfirmed);
        }
        final current = read(change.entryId);
        if (current.revision != change.expectedRevision) {
          throw const CareTrackerException(CareFailure.conflict);
        }
        if (change.next == null) {
          _deleted.add(change.entryId);
          _data.remove(change.entryId);
        } else {
          _data[change.entryId] = change.next!.copy(
            revision: current.revision + 1,
          );
        }
        _applied.add(change.id);
        _changes.add(null);
        if (outcome == CareWriteOutcome.lostResponse) {
          throw const CareTrackerException(CareFailure.unconfirmed);
        }
      } finally {
        _pending.remove(change.id);
      }
    });
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    unawaited(_changes.close());
  }
}
