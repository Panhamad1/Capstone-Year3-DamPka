import 'package:flutter/material.dart';

import '../../data/models/plant_summary.dart';
import '../../l10n/app_localizations.dart';
import '../../platform/source_link.dart';
import 'library_widgets.dart';

class CataloguePhoto extends StatelessWidget {
  const CataloguePhoto({
    super.key,
    required this.image,
    required this.label,
    required this.fallback,
    this.height,
  });

  final PlantLibraryImage? image;
  final String label;
  final Widget fallback;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final photo = image;
    if (photo == null) return fallback;
    return ColoredBox(
      color: const Color(0xFFF6F9F6),
      child: Image.network(
        photo.url.toString(),
        fit: BoxFit.contain,
        width: double.infinity,
        height: height,
        semanticLabel: label,
        errorBuilder: (context, error, stackTrace) => fallback,
      ),
    );
  }
}

class CataloguePhotoCredit extends StatelessWidget {
  const CataloguePhotoCredit({super.key, required this.photo});

  final PlantLibraryImage photo;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final licenceUrl = photo.licenceUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (photo.caption case final caption?)
          Text(caption, style: libraryText(context, 14)),
        Text(
          '${photo.creator} · ${photo.licence}',
          style: libraryText(context, 13),
        ),
        if (photo.caption != null)
          Text(strings.detailsPhotoResized, style: libraryText(context, 13)),
        Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: () => openPlantSource(photo.sourcePageUrl),
              child: Text(strings.detailsPhotoSource),
            ),
            if (licenceUrl != null)
              TextButton(
                onPressed: () => openPlantSource(licenceUrl),
                child: Text(photo.licence),
              ),
          ],
        ),
      ],
    );
  }
}
