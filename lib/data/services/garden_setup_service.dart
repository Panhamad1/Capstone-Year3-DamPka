import '../models/garden_setup_draft.dart';

abstract interface class GardenSetupStore {
  Future<GardenSetupReceipt> save(GardenSetupOperation operation);
}

/// Preview orchestration only. A real backend must independently validate
/// identity, ownership, publication, template eligibility and idempotency.
class GardenSetupService {
  GardenSetupService(this.store);
  final GardenSetupStore store;
  int _sequence = 0;
  final Map<String, Future<GardenSetupReceipt>> _pending = {};

  static int? parseInterval(String input) {
    final value = input.trim();
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) return null;
    final days = int.tryParse(value);
    return days != null && days > 0 ? days : null;
  }

  GardenSetupOperation prepare(GardenSetupDraft draft) {
    if (!draft.details.applicableStages.contains(draft.stage) ||
        draft.nickname.runes.length > 100 ||
        draft.conditions.values.any((value) => value.runes.length > 200) ||
        (draft.checkIntervalDays != null && draft.checkIntervalDays! <= 0)) {
      throw ArgumentError('Invalid preview garden draft');
    }
    return GardenSetupOperation('preview-add-${++_sequence}', draft);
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
