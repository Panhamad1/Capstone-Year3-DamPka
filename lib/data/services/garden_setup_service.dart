import '../models/garden_setup_draft.dart';
import 'operation_id.dart';

abstract interface class GardenSetupStore {
  Future<GardenSetupReceipt> save(GardenSetupOperation operation);
}

/// Keeps the same immutable operation through a retry.
class GardenSetupService {
  GardenSetupService(this.store);
  final GardenSetupStore store;
  final Map<String, Future<GardenSetupReceipt>> _pending = {};

  static int? parseInterval(String input) {
    final value = input.trim();
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) return null;
    final days = int.tryParse(value);
    return days != null && days > 0 && days <= 3650 ? days : null;
  }

  GardenSetupOperation prepare(GardenSetupDraft draft) {
    if ((draft.stage != null &&
            !draft.details.applicableStages.contains(draft.stage)) ||
        draft.nickname.runes.length > 100 ||
        draft.conditions.values.any((value) => value.runes.length > 200) ||
        (draft.checkIntervalDays != null &&
            (draft.checkIntervalDays! <= 0 ||
                draft.checkIntervalDays! > 3650))) {
      throw ArgumentError('Invalid garden draft');
    }
    return GardenSetupOperation(newOperationId(), draft);
  }

  /// Simultaneous submissions share one request; retries retain the operation.
  Future<GardenSetupReceipt> save(GardenSetupOperation operation) {
    return _pending.putIfAbsent(operation.id, () async {
      try {
        return await Future.sync(() => store.save(operation));
      } finally {
        _pending.remove(operation.id);
      }
    });
  }
}
