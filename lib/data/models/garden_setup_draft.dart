import 'plant_details_preview_data.dart';

/// UI choices only, not database column names or a mutation API contract.
enum GrowingCondition { climate, place, sunlight, potSize, medium, rain }

class GardenSetupDraft {
  GardenSetupDraft({
    required this.details,
    required this.nickname,
    required DateTime startDate,
    required this.stage,
    required Map<GrowingCondition, String> conditions,
    required this.checkIntervalDays,
  }) : startDate = DateTime(startDate.year, startDate.month, startDate.day),
       conditions = Map.unmodifiable(conditions);

  final PlantDetailsPreviewData details;
  final String nickname;
  final DateTime startDate;
  final PlantGrowthStage stage;
  final Map<GrowingCondition, String> conditions;
  final int? checkIntervalDays;
}

/// A stable operation and immutable snapshot for a single mock creation.
class GardenSetupOperation {
  const GardenSetupOperation(this.id, this.draft);
  final String id;
  final GardenSetupDraft draft;
}

class GardenSetupReceipt {
  const GardenSetupReceipt({required this.entryId, required this.draft});
  final String entryId;
  final GardenSetupDraft draft;
}

enum GardenSetupFailure { notConfirmed, expired }

class GardenSetupException implements Exception {
  const GardenSetupException(this.failure);
  final GardenSetupFailure failure;
}
