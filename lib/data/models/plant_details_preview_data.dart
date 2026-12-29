import 'plant_summary.dart';
import 'plant_profile.dart';

/// Confirmed stage IDs, not photo availability or age predictions.
enum PlantGrowthStage {
  young('YOUNG'),
  active('ACTIVE'),
  flowerHarvest('FLOWER_HARVEST'),
  slowRest('SLOW_REST');

  const PlantGrowthStage(this.id);
  final String id;
}

enum PlantCareItemType {
  startStep,
  careTask,
  milestone,
  warningSign;

  static PlantCareItemType fromJson(Object? value) => switch (value) {
    'Start step' => startStep,
    'Care task' => careTask,
    'Milestone' => milestone,
    'Warning sign' => warningSign,
    _ => throw const FormatException('Invalid care item type'),
  };
}

typedef PlantCareItem = ({PlantCareItemType type, String description});

/// View data for the local mock and staging details routes.
class PlantDetailsPreviewData {
  PlantDetailsPreviewData({
    required this.plant,
    required List<PlantGrowthStage> applicableStages,
    List<PlantCareItem> careItems = const [],
    Map<PlantGrowthStage, List<PlantLibraryImage>> stagePhotos = const {},
    this.profile,
  }) : applicableStages = List.unmodifiable(applicableStages),
       careItems = List.unmodifiable(careItems),
       stagePhotos = Map.unmodifiable({
         for (final entry in stagePhotos.entries)
           entry.key: List<PlantLibraryImage>.unmodifiable(entry.value),
       }) {
    if (applicableStages.toSet().length != applicableStages.length) {
      throw ArgumentError('Duplicate applicable growth stage');
    }
  }

  final PlantSummary plant;
  final List<PlantGrowthStage> applicableStages;
  final List<PlantCareItem> careItems;
  final Map<PlantGrowthStage, List<PlantLibraryImage>> stagePhotos;
  final PlantProfile? profile;

  // Reviewed existing photos with visible blooms or fruit. A replacement
  // image must be reviewed independently, even for the same species.
  List<PlantLibraryImage> referencesFor(PlantGrowthStage? stage) {
    if (stage == null || !applicableStages.contains(stage)) return const [];
    final specific = stagePhotos[stage];
    if (specific != null && specific.isNotEmpty) return specific;
    if (stage != PlantGrowthStage.flowerHarvest) return const [];
    const floweringOrFruiting = {
      'PLANT-006': 'main-8f72e55fbd82aca4.jpg',
      'PLANT-011': 'main-a0d014e6d7727f7c.jpg',
      'PLANT-013': 'main-1ffead04cb345d14.jpg',
      'PLANT-019': 'main-a878d46fc41e50d6.jpg',
      'PLANT-021': 'main-1881177e155152a3.jpg',
      'PLANT-022': 'main-8ac4867610ef21db.jpg',
      'PLANT-024': 'main-25864d57a0105ce0.jpg',
      'PLANT-025': 'main-fc233d2f15d4970c.jpg',
      'PLANT-027': 'main-705b81b07f665911.jpg',
      'PLANT-028': 'main-bce243b540690617.jpg',
    };
    final name = floweringOrFruiting[plant.plantId];
    final image = plant.image;
    if (name != null &&
        image != null &&
        image.url.path.endsWith(
          '/dampka-catalogue-images/${plant.plantId}/$name',
        )) {
      return [image];
    }
    return const [];
  }

  // An unmatched image must carry the pending-stage notice.
  PlantLibraryImage? generalReferenceFor(PlantGrowthStage? stage) {
    if (stage == null ||
        !applicableStages.contains(stage) ||
        referencesFor(stage).isNotEmpty) {
      return null;
    }
    return plant.image;
  }

  factory PlantDetailsPreviewData.fromCatalogue(
    PlantSummary plant,
    Map<String, dynamic> data,
  ) {
    final stageIds = data['growth_stage_ids'];
    final items = data['care_items'];
    if (stageIds is! List || items is! List) {
      throw const FormatException('Missing catalogue details');
    }
    final stages = stageIds
        .map(
          (id) => PlantGrowthStage.values.firstWhere(
            (stage) => stage.id == id,
            orElse: () => throw const FormatException('Invalid growth stage'),
          ),
        )
        .toList();
    if (stages.toSet().length != stages.length) {
      throw const FormatException('Duplicate growth stage');
    }
    final care = <PlantCareItem>[];
    for (final item in items) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid care item');
      }
      final description = item['description'];
      if (description is! String || description.trim().isEmpty) {
        throw const FormatException('Invalid care item description');
      }
      care.add((
        type: PlantCareItemType.fromJson(item['item_type']),
        description: description,
      ));
    }
    final photos = <PlantGrowthStage, List<PlantLibraryImage>>{};
    if (data.containsKey('stage_photos')) {
      final entries = data['stage_photos'];
      if (entries is! List || entries.length > 24) {
        throw const FormatException('Invalid stage photos');
      }
      for (final entry in entries) {
        if (entry is! Map<String, dynamic> ||
            entry['image'] is! Map<String, dynamic>) {
          throw const FormatException('Invalid stage photo');
        }
        final stage = stages.firstWhere(
          (stage) => stage.id == entry['stage_id'],
          orElse: () => throw const FormatException('Invalid photo stage'),
        );
        (photos[stage] ??= []).add(PlantLibraryImage.fromJson(entry['image']));
      }
    }
    return PlantDetailsPreviewData(
      plant: plant,
      applicableStages: stages,
      careItems: care,
      stagePhotos: photos,
      profile: data['profile'] == null
          ? null
          : PlantProfile.fromJson(data['profile']),
    );
  }
}
