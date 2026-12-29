import 'garden_setup_draft.dart';
import 'my_garden_state.dart';

/// Preview domain types only. These are not Supabase rows or API contracts.
enum CareTaskKind { check, fertilizer, custom }

enum CareRecordKind { observation, watered, fertilized, taskDone }

enum MoistureObservation { dry, moist, wet }

enum CareItemKind { checklist, milestone }

class PersonalCareTask {
  const PersonalCareTask({
    required this.id,
    required this.kind,
    this.title = '',
    this.instructions = '',
    this.intervalDays,
  });
  final String id;
  final CareTaskKind kind;
  final String title;
  final String instructions;
  final int? intervalDays;
}

class PersonalPlanItem {
  const PersonalPlanItem({
    required this.id,
    required this.kind,
    required this.text,
    this.completedOn,
  });
  final String id;
  final CareItemKind kind;
  final String text;
  final DateTime? completedOn;
}

class CareRecord {
  const CareRecord({
    required this.id,
    required this.kind,
    required this.occurredAt,
    this.note = '',
    this.moisture,
    this.taskId,
  });
  final String id;
  final CareRecordKind kind;
  final DateTime occurredAt;
  final String note;
  final MoistureObservation? moisture;
  final String? taskId;
}

class CareTrackerData {
  CareTrackerData({
    required this.entry,
    this.revision = 0,
    List<PersonalCareTask> tasks = const [],
    List<PersonalPlanItem> items = const [],
    List<CareRecord> records = const [],
    this.note = '',
  }) : tasks = List.unmodifiable(tasks),
       items = List.unmodifiable(items),
       records = List.unmodifiable(records);
  factory CareTrackerData.fromEntry(MyGardenEntry entry) => CareTrackerData(
    entry: entry,
    tasks: [
      PersonalCareTask(
        id: 'check',
        kind: CareTaskKind.check,
        intervalDays: entry.draft.checkIntervalDays,
      ),
    ],
  );
  final MyGardenEntry entry;
  final int revision;
  final List<PersonalCareTask> tasks;
  final List<PersonalPlanItem> items;
  final List<CareRecord> records;
  final String note;
  String get id => entry.id;
  GardenSetupDraft get draft => entry.draft;
  PersonalCareTask? task(String id) {
    for (final task in tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  List<PersonalPlanItem> itemsOf(CareItemKind kind) =>
      items.where((item) => item.kind == kind).toList(growable: false);
  DateTime? lastDone(PersonalCareTask task) {
    DateTime? last = task.kind == CareTaskKind.check
        ? entry.lastCheckedOn
        : null;
    for (final record in records) {
      final matches = switch (task.kind) {
        CareTaskKind.check => record.kind == CareRecordKind.observation,
        CareTaskKind.fertilizer => record.kind == CareRecordKind.fertilized,
        CareTaskKind.custom =>
          record.kind == CareRecordKind.taskDone && record.taskId == task.id,
      };
      if (matches && (last == null || record.occurredAt.isAfter(last))) {
        last = record.occurredAt;
      }
    }
    return last;
  }

  DateTime? nextDue(PersonalCareTask task) =>
      !entry.active || task.intervalDays == null
      ? null
      : gardenAddDays(lastDone(task) ?? draft.startDate, task.intervalDays!);
  GardenCheckDue due(PersonalCareTask task, DateTime today) {
    final next = nextDue(task);
    if (next == null) return GardenCheckDue.off;
    final day = gardenDay(today);
    return next.isBefore(day)
        ? GardenCheckDue.overdue
        : next.isAfter(day)
        ? GardenCheckDue.upcoming
        : GardenCheckDue.today;
  }

  CareTrackerData copy({
    MyGardenEntry? entry,
    int? revision,
    List<PersonalCareTask>? tasks,
    List<PersonalPlanItem>? items,
    List<CareRecord>? records,
    String? note,
  }) => CareTrackerData(
    entry: entry ?? this.entry,
    revision: revision ?? this.revision,
    tasks: tasks ?? this.tasks,
    items: items ?? this.items,
    records: records ?? this.records,
    note: note ?? this.note,
  );
}

enum CareTrackerAccess { active, expired, forbidden }

enum CareWriteOutcome { success, failure, lostResponse, expired, forbidden }

enum CareFailure { unconfirmed, expired, forbidden, conflict, missing }

class CareTrackerException implements Exception {
  const CareTrackerException(this.failure);
  final CareFailure failure;
}

/// Frozen proposed change and stable retry identity for the local mock store.
class CareChange {
  const CareChange({
    required this.id,
    required this.entryId,
    required this.expectedRevision,
    required this.next,
  });
  final String id;
  final String entryId;
  final int expectedRevision;
  final CareTrackerData? next;
}
