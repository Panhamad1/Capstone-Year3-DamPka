import 'package:smart_plant_companion/data/models/plant_details_preview_data.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';

/// Applicability of the four Figma samples recorded in the design handoff.
/// This is preview data only; it is not fetched from Supabase or inferred from photos.
PlantDetailsPreviewData mockPlantDetails(PlantSummary selectedPlant) {
  if (!const {
    'PLANT-001',
    'PLANT-002',
    'PLANT-006',
    'PLANT-030',
  }.contains(selectedPlant.plantId)) {
    throw ArgumentError('No details fixture for this plant');
  }
  return PlantDetailsPreviewData(
    plant: selectedPlant,
    applicableStages: [
      PlantGrowthStage.young,
      PlantGrowthStage.active,
      if (const {'PLANT-006', 'PLANT-030'}.contains(selectedPlant.plantId))
        PlantGrowthStage.flowerHarvest,
      PlantGrowthStage.slowRest,
    ],
  );
}
