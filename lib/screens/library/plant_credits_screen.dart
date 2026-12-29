import 'package:flutter/material.dart';

import '../../data/models/plant_summary.dart';
import '../../data/models/plant_profile.dart';
import '../../platform/source_link.dart';
import '../../l10n/app_localizations.dart';
import 'catalogue_photo.dart';
import 'library_widgets.dart';

class PlantCreditsScreen extends StatelessWidget {
  const PlantCreditsScreen({super.key, required this.plant, this.profile});
  final PlantSummary plant;
  final PlantProfile? profile;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return LibraryFormPage(
      title: s.detailsCreditsTitle,
      onBack: () => Navigator.of(context).pop(),
      children: [
        Text(
          '${plant.displayName(s.localeName)}\n${plant.scientificName}',
          style: libraryText(context, 14),
        ),
        if (profile == null || profile!.sources.isEmpty)
          LibraryCard(
            title: s.detailsResearchSources,
            description: s.detailsResearchPending,
          ),
        for (final source in profile?.sources ?? <PlantReference>[]) ...[
          LibraryCard(title: source.supports, description: source.notes),
          LibraryButton(
            source.url.host,
            onPressed: () => openPlantSource(source.url),
          ),
          SelectableText(
            source.url.toString(),
            style: libraryText(context, 13),
          ),
        ],
        if (plant.image case final photo?)
          CataloguePhotoCredit(photo: photo)
        else
          LibraryCard(
            title: s.detailsNoPhotoTitle,
            description: s.detailsCreditsPending,
          ),
      ],
    );
  }
}
