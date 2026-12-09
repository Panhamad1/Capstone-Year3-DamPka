import 'package:smart_plant_companion/data/models/garden_setup_draft.dart';
import 'package:smart_plant_companion/data/services/garden_setup_service.dart';

enum MockGardenSaveOutcome { success, failure, lostResponse, expired }

/// This store has no HTTP client, token, database or persistent storage.
/// All entries belong to one synthetic account and vanish on restart.
class MockGardenSetupStore implements GardenSetupStore {
  MockGardenSaveOutcome outcome = MockGardenSaveOutcome.success;
  final Map<String, GardenSetupReceipt> _confirmed = {};
  List<GardenSetupReceipt> get entries => List.unmodifiable(_confirmed.values);

  @override
  Future<GardenSetupReceipt> save(GardenSetupOperation operation) async {
    final reply = outcome;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (reply == MockGardenSaveOutcome.expired) {
      throw const GardenSetupException(GardenSetupFailure.expired);
    }
    final existing = _confirmed[operation.id];
    if (existing != null) return existing;
    if (reply == MockGardenSaveOutcome.failure) {
      throw const GardenSetupException(GardenSetupFailure.notConfirmed);
    }
    final receipt = GardenSetupReceipt(
      entryId: 'mock-entry-${_confirmed.length + 1}',
      draft: operation.draft,
    );
    _confirmed[operation.id] = receipt;
    if (reply == MockGardenSaveOutcome.lostResponse) {
      throw const GardenSetupException(GardenSetupFailure.notConfirmed);
    }
    return receipt;
  }
}
