import 'package:flutter/material.dart';

import '../../data/models/plant_summary.dart';
import '../../l10n/app_localizations.dart';
import 'library_widgets.dart';

class PlantCreditsScreen extends StatelessWidget {
  const PlantCreditsScreen({super.key, required this.plant});
  final PlantSummary plant;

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
        LibraryCard(
          title: s.detailsResearchSources,
          description: s.detailsResearchPending,
        ),
        LibraryCard(
          title: s.detailsNoPhotoTitle,
          description: s.detailsCreditsPending,
        ),
      ],
    );
  }
}
