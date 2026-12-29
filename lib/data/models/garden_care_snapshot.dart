import 'garden_entry_summary.dart';
import 'plant_details_preview_data.dart';
import 'my_garden_state.dart';

/// Saved private copies, kept separate from catalogue templates and mock plans.
class GardenCareSnapshot {
  GardenCareSnapshot({
    required this.entry,
    required List<SavedCareItem> tasks,
    this.revision = 0,
    this.notes = '',
    List<SavedCareRecord> records = const [],
    Map<String, String?> settings = const {},
    List<PlantGrowthStage> applicableStages = const [],
  }) : applicableStages = List.unmodifiable(applicableStages),
       settings = Map.unmodifiable(settings),
       tasks = List.unmodifiable(tasks),
       records = List.unmodifiable(records);
  final GardenEntrySummary entry;
  final List<SavedCareItem> tasks;
  final int revision;
  final String notes;
  final List<SavedCareRecord> records;
  final Map<String, String?> settings;
  final List<PlantGrowthStage> applicableStages;

  factory GardenCareSnapshot.fromJson(
    Map<String, dynamic> json,
    String entryId,
  ) {
    final raw = json['entry'];
    final tasks = json['tasks'];
    if (raw is! Map<String, dynamic> || tasks is! List || tasks.length > 1000) {
      throw const FormatException('Missing private care plan');
    }
    final entry = GardenEntrySummary.fromJson(raw);
    if (entry.id != entryId ||
        entry.startDate == null ||
        entry.active == null) {
      throw const FormatException('Invalid private entry');
    }
    final parsed = tasks.map(SavedCareItem.fromJson).toList();
    if (parsed.map((task) => task.id).toSet().length != parsed.length) {
      throw const FormatException('Duplicate copied item');
    }
    final revision = json['revision'] ?? 0;
    final notes = json['notes'] ?? '';
    final records = json['records'] ?? const [];
    final settings = json['settings'] ?? const <String, dynamic>{};
    final stages = json['applicable_stages'] ?? const [];
    if (revision is! int ||
        revision < 0 ||
        notes is! String ||
        notes.runes.length > 4000 ||
        records is! List ||
        records.length > 100 ||
        settings is! Map<String, dynamic> ||
        settings.values.any(
          (v) => v != null && (v is! String || v.runes.length > 200),
        ) ||
        stages is! List ||
        stages.length > 4 ||
        stages.toSet().length != stages.length ||
        stages.any(
          (v) => !PlantGrowthStage.values.any((stage) => stage.id == v),
        )) {
      throw const FormatException('Invalid workspace');
    }
    return GardenCareSnapshot(
      entry: entry,
      tasks: parsed,
      revision: revision,
      notes: notes,
      records: records.map(SavedCareRecord.fromJson).toList(),
      settings: settings.cast<String, String?>(),
      applicableStages: [
        for (final id in stages)
          PlantGrowthStage.values.firstWhere((s) => s.id == id),
      ],
    );
  }
}

class SavedCareItem {
  const SavedCareItem({
    required this.id,
    required this.type,
    required this.description,
    required this.reminderEnabled,
    required this.isDone,
    this.intervalDays,
    this.recordKind = 'custom',
    this.lastDoneAt,
  });
  final String id, description;
  final PlantCareItemType type;
  final bool reminderEnabled, isDone;
  final int? intervalDays;
  final String recordKind;
  final DateTime? lastDoneAt;

  DateTime? nextDue(GardenEntrySummary entry) =>
      entry.active != true ||
          !reminderEnabled ||
          intervalDays == null ||
          entry.startDate == null
      ? null
      : gardenAddDays(lastDoneAt?.toLocal() ?? entry.startDate!, intervalDays!);

  factory SavedCareItem.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['garden_task_id'] is! String ||
        (value['garden_task_id'] as String).isEmpty ||
        value['description'] is! String ||
        (value['description'] as String).trim().isEmpty ||
        value['reminder_enabled'] is! bool ||
        value['is_done'] is! bool) {
      throw const FormatException('Invalid copied item');
    }
    final interval = value['interval_days'];
    final kind = value['record_kind'] ?? 'custom';
    final last = value['last_done_at'];
    if (interval != null &&
            (interval is! int || interval < 1 || interval > 3650) ||
        !['check', 'fertilizer', 'custom'].contains(kind) ||
        last != null && (last is! String || DateTime.tryParse(last) == null)) {
      throw const FormatException('Invalid task schedule');
    }
    return SavedCareItem(
      id: value['garden_task_id'] as String,
      type: PlantCareItemType.fromJson(value['item_type']),
      description: value['description'] as String,
      reminderEnabled: value['reminder_enabled'] as bool,
      isDone: value['is_done'] as bool,
      intervalDays: interval as int?,
      recordKind: kind as String,
      lastDoneAt: last == null ? null : DateTime.parse(last as String),
    );
  }
}

class SavedCareRecord {
  const SavedCareRecord({
    required this.id,
    required this.kind,
    required this.occurredAt,
    required this.note,
    this.moisture,
    this.taskDescription,
  });
  final String id, kind, note;
  final String? moisture, taskDescription;
  final DateTime occurredAt;
  factory SavedCareRecord.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['record_id'] is! String ||
        ![
          'observation',
          'watered',
          'fertilized',
          'taskDone',
        ].contains(value['kind']) ||
        value['occurred_at'] is! String ||
        DateTime.tryParse(value['occurred_at'] as String) == null ||
        value['note'] is! String ||
        (value['note'] as String).runes.length > 2000 ||
        (value['kind'] == 'observation'
            ? !['dry', 'moist', 'wet'].contains(value['moisture'])
            : value['moisture'] != null) ||
        value['task_description'] != null &&
            value['task_description'] is! String) {
      throw const FormatException('Invalid care record');
    }
    return SavedCareRecord(
      id: value['record_id'] as String,
      kind: value['kind'] as String,
      occurredAt: DateTime.parse(value['occurred_at'] as String),
      note: value['note'] as String,
      moisture: value['moisture'] as String?,
      taskDescription: value['task_description'] as String?,
    );
  }
}

class GardenHistoryPage {
  GardenHistoryPage(List<SavedCareRecord> records, this.nextOffset)
    : records = List.unmodifiable(records);
  final List<SavedCareRecord> records;
  final int? nextOffset;
  factory GardenHistoryPage.fromJson(Map<String, dynamic> json, int offset) {
    final rows = json['records'], next = json['next_offset'];
    if (rows is! List ||
        rows.length > 20 ||
        !json.containsKey('next_offset') ||
        (next != null &&
            (next is! int || next != offset + 20 || rows.length != 20))) {
      throw const FormatException('Invalid history page');
    }
    final records = rows.map(SavedCareRecord.fromJson).toList();
    if (records.map((r) => r.id).toSet().length != records.length) {
      throw const FormatException('Duplicate history');
    }
    return GardenHistoryPage(records, next as int?);
  }
}
