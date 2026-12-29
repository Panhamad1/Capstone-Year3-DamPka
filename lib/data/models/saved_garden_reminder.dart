import 'garden_care_snapshot.dart';
import 'garden_entry_summary.dart';
import 'my_garden_state.dart';

class SavedGardenReminder {
  const SavedGardenReminder(this.entry, this.task);
  final GardenEntrySummary entry;
  final SavedCareItem task;
  DateTime get dueOn => task.nextDue(entry)!;
  GardenCheckDue due(DateTime today) => gardenReminderDue(dueOn, today);
  factory SavedGardenReminder.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['entry'] is! Map<String, dynamic>) {
      throw const FormatException('Invalid reminder');
    }
    final entry = GardenEntrySummary.fromJson(
      value['entry'] as Map<String, dynamic>,
    );
    final task = SavedCareItem.fromJson(value['task']);
    if (task.nextDue(entry) == null) {
      throw const FormatException('Missing schedule');
    }
    return SavedGardenReminder(entry, task);
  }
}
