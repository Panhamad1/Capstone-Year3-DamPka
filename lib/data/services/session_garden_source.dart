import '../models/garden_setup_draft.dart';
import '../models/my_garden_state.dart';
import '../models/session_exception.dart';
import 'garden_setup_service.dart';
import 'my_garden_service.dart';
import 'session_service.dart';

/// Adapts verified private operations to the existing garden UI services.
class SessionGardenSource implements GardenSetupStore, MyGardenSource {
  const SessionGardenSource(this.session);
  final SessionService session;
  @override
  Future<List<MyGardenEntry>> load() async {
    try {
      final data = await session.gardenDashboard();
      return [
        for (final entry in data.entries)
          MyGardenEntry.fromSummary(
            entry,
            reminders: [
              for (final reminder in data.reminders.where(
                (r) => r.entry.id == entry.id,
              ))
                GardenReminder(
                  kind: switch (reminder.task.recordKind) {
                    'check' => GardenReminderKind.check,
                    'fertilizer' => GardenReminderKind.fertilizer,
                    _ => GardenReminderKind.custom,
                  },
                  dueOn: reminder.dueOn,
                  title: reminder.task.description,
                ),
            ],
          ),
      ];
    } on SessionException catch (e) {
      throw MyGardenReadException(
        e.statusCode == 401 || e.code == 'invalid_session'
            ? MyGardenReadFailure.sessionRequired
            : e.statusCode == 403
            ? MyGardenReadFailure.forbidden
            : MyGardenReadFailure.unavailable,
      );
    }
  }

  @override
  Future<GardenSetupReceipt> save(GardenSetupOperation operation) async {
    try {
      return await session.createGarden(operation);
    } on SessionException catch (e) {
      throw GardenSetupException(
        e.statusCode == 401 || e.code == 'invalid_session'
            ? GardenSetupFailure.expired
            : GardenSetupFailure.notConfirmed,
      );
    }
  }
}
