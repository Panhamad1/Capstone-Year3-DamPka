import 'garden_entry_summary.dart';
import 'garden_setup_draft.dart';

/// Calendar dates, not elapsed 24-hour periods (which can cross DST changes).
DateTime gardenDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime gardenAddDays(DateTime value, int days) {
  final civil = DateTime.utc(value.year, value.month, value.day + days);
  return DateTime(civil.year, civil.month, civil.day);
}

enum GardenCheckDue { off, overdue, today, upcoming }

enum GardenReminderKind { check, fertilizer, custom }

class GardenReminder {
  const GardenReminder({
    required this.kind,
    required this.dueOn,
    this.title = '',
  });
  final GardenReminderKind kind;
  final DateTime dueOn;
  final String title;
}

GardenCheckDue gardenReminderDue(DateTime due, DateTime today) {
  final day = gardenDay(today);
  return due.isBefore(day)
      ? GardenCheckDue.overdue
      : due.isAfter(day)
      ? GardenCheckDue.upcoming
      : GardenCheckDue.today;
}

/// Local UI input, not a database row or an API response contract.
/// A check comes only from the interval explicitly chosen for this entry.
class MyGardenEntry {
  MyGardenEntry({
    required GardenSetupReceipt receipt,
    this.lastCheckedOn,
    this.active = true,
    List<GardenReminder> extraReminders = const [],
  }) : _receipt = receipt,
       summary = null,
       extraReminders = List.unmodifiable(extraReminders) {
    if (receipt.entryId.isEmpty ||
        (draft.checkIntervalDays != null && draft.checkIntervalDays! <= 0)) {
      throw ArgumentError('Invalid garden entry identity or check interval');
    }
    final last = lastCheckedOn;
    if (last != null && gardenDay(last).isBefore(receipt.draft.startDate)) {
      throw ArgumentError('A check cannot precede the entry start date');
    }
  }
  MyGardenEntry.fromSummary(
    GardenEntrySummary entry, {
    List<GardenReminder> reminders = const [],
  }) : _receipt = null,
       summary = entry,
       lastCheckedOn = null,
       active = entry.active ?? true,
       extraReminders = List.unmodifiable(reminders);

  final GardenSetupReceipt? _receipt;
  final GardenEntrySummary? summary;
  GardenSetupReceipt get receipt =>
      _receipt ?? (throw StateError('Garden details are unavailable'));
  final DateTime? lastCheckedOn;
  final bool active;
  final List<GardenReminder> extraReminders;
  List<GardenReminder> get reminders => !active
      ? const []
      : [
          if (nextCheckOn != null)
            GardenReminder(kind: GardenReminderKind.check, dueOn: nextCheckOn!),
          ...extraReminders,
        ];
  GardenReminder? get nextReminder {
    final sorted = [...reminders]..sort((a, b) => a.dueOn.compareTo(b.dueOn));
    return sorted.firstOrNull;
  }

  String get id => summary?.id ?? receipt.entryId;
  GardenSetupDraft get draft => receipt.draft;

  DateTime? get nextCheckOn {
    final interval = _receipt?.draft.checkIntervalDays;
    if (!active || interval == null) return null;
    return gardenAddDays(lastCheckedOn ?? draft.startDate, interval);
  }

  GardenCheckDue dueOn(DateTime today) {
    final due = nextCheckOn;
    if (due == null) return GardenCheckDue.off;
    final day = gardenDay(today);
    if (due.isBefore(day)) return GardenCheckDue.overdue;
    if (due.isAfter(day)) return GardenCheckDue.upcoming;
    return GardenCheckDue.today;
  }
}

enum MyGardenStatus { loading, ready, error, sessionRequired, forbidden }

class MyGardenState {
  MyGardenState({
    required this.status,
    required DateTime today,
    List<MyGardenEntry> entries = const [],
  }) : today = gardenDay(today),
       entries = List.unmodifiable(
         status == MyGardenStatus.ready ? entries : const <MyGardenEntry>[],
       );
  final MyGardenStatus status;
  final DateTime today;
  final List<MyGardenEntry> entries;
  bool get isEmpty => status == MyGardenStatus.ready && entries.isEmpty;
  int count(GardenCheckDue due) => due == GardenCheckDue.off
      ? entries.where((entry) => entry.dueOn(today) == due).length
      : entries
            .expand((entry) => entry.reminders)
            .where(
              (reminder) => gardenReminderDue(reminder.dueOn, today) == due,
            )
            .length;
  int get needsAttention =>
      count(GardenCheckDue.overdue) + count(GardenCheckDue.today);
}

enum MyGardenReadFailure { unavailable, sessionRequired, forbidden }

class MyGardenReadException implements Exception {
  const MyGardenReadException(this.failure);
  final MyGardenReadFailure failure;
}
