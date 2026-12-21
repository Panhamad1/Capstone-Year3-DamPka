import '../services/operation_id.dart';
import 'garden_care_snapshot.dart';

typedef CarePlanText = ({String id, String description});

/// Frozen desired personal plan. Retry keeps the same task and operation IDs.
class GardenCareEdit {
  factory GardenCareEdit(GardenCareSnapshot base, List<String> descriptions) {
    if (descriptions.length != base.tasks.length) {
      throw ArgumentError('Text-only edit must retain every item');
    }
    return GardenCareEdit.plan(base, [
      for (var i = 0; i < descriptions.length; i++)
        (id: base.tasks[i].id, description: descriptions[i]),
    ]);
  }

  GardenCareEdit.plan(GardenCareSnapshot base, List<CarePlanText> tasks)
    : id = newOperationId(),
      entryId = base.entry.id,
      original = List.unmodifiable(base.tasks),
      tasks = List.unmodifiable(
        tasks.map(
          (task) => (id: task.id, description: task.description.trim()),
        ),
      ) {
    if (original.length > 1000 ||
        this.tasks.length > 1000 ||
        this.tasks.map((task) => task.id).toSet().length != this.tasks.length ||
        this.tasks.any(
          (task) =>
              task.id.isEmpty ||
              task.description.isEmpty ||
              task.description.runes.length > 2000,
        )) {
      throw ArgumentError('Invalid personal care text');
    }
  }
  final String id, entryId;
  final List<SavedCareItem> original;
  final List<CarePlanText> tasks;
  List<String> get descriptions =>
      List.unmodifiable(tasks.map((task) => task.description));

  Map<String, dynamic> toRequest() => {
    'action': 'gardens.plan.save',
    'operation_id': id,
    'garden_entry_id': entryId,
    'expected_tasks': [
      for (final task in original)
        {'garden_task_id': task.id, 'description': task.description},
    ],
    'tasks': [
      for (final task in tasks)
        {'garden_task_id': task.id, 'description': task.description},
    ],
  };
}
