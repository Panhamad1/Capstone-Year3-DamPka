import 'plant_summary.dart';

/// Confirmed stage IDs, not photo availability or age predictions.
enum PlantGrowthStage {
  young('YOUNG'),
  active('ACTIVE'),
  flowerHarvest('FLOWER_HARVEST'),
  slowRest('SLOW_REST');

  const PlantGrowthStage(this.id);
  final String id;
}

/// UI-only input for the unreviewed detail preview, not a server API contract.
/// No researched care facts, approved photographs or source links are supplied.
class PlantDetailsPreviewData {
  PlantDetailsPreviewData({
    required this.plant,
    required List<PlantGrowthStage> applicableStages,
  }) : applicableStages = List.unmodifiable(applicableStages) {
    if (applicableStages.toSet().length != applicableStages.length) {
      throw ArgumentError('Duplicate applicable growth stage');
    }
  }

  final PlantSummary plant;
  final List<PlantGrowthStage> applicableStages;
}
