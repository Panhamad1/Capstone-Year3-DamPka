import 'package:flutter/material.dart';

import '../../data/models/plant_library_state.dart';
import '../../data/models/plant_summary.dart';
import '../../l10n/app_localizations.dart';
import 'catalogue_photo.dart';
import 'library_widgets.dart';

enum LibraryResultsMode { library, search, filtered }

/// Cards receive optional illustrations from the caller, not hardcoded plant IDs.
class LibraryResultsScreen extends StatelessWidget {
  const LibraryResultsScreen({
    super.key,
    required this.state,
    required this.mode,
    required this.onBack,
    required this.onSearch,
    required this.onFilters,
    required this.onClearSearch,
    required this.onClearFilters,
    required this.onPlantSelected,
    required this.onTabSelected,
    this.illustrationBuilder,
    this.isPreview = false,
    this.onNextPage,
    this.onPreviousPage,
  });
  final PlantLibraryState state;
  final LibraryResultsMode mode;
  final VoidCallback onBack;
  final VoidCallback onSearch;
  final VoidCallback onFilters;
  final VoidCallback onClearSearch;
  final VoidCallback onClearFilters;
  final ValueChanged<PlantSummary> onPlantSelected;
  final ValueChanged<int> onTabSelected;
  final Widget Function(PlantSummary)? illustrationBuilder;
  final bool isPreview;
  final VoidCallback? onNextPage, onPreviousPage;

  List<Widget> _pageControls(BuildContext context) {
    final s = AppLocalizations.of(context), page = state.page!;
    return [
      if (page.offset > 0 && onPreviousPage != null)
        LibraryButton(s.libraryPreviousPage, onPressed: onPreviousPage!),
      if (page.nextOffset != null && onNextPage != null)
        LibraryButton(s.libraryNextPage, onPressed: onNextPage!),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final page = state.page!;
    if (mode != LibraryResultsMode.library && !page.hasNoMatches) {
      return LibraryFormPage(
        title: mode == LibraryResultsMode.search
            ? s.librarySearchResults
            : s.libraryMatchingPlants,
        onBack: onBack,
        children: [
          if (mode == LibraryResultsMode.filtered) ...[
            LibrarySelectionCard(
              label: s.libraryDifficulty,
              value: difficultyLabel(s, state.search.difficulty),
            ),
            LibrarySelectionCard(
              label: s.libraryCategory,
              value: categoryLabel(s, state.search.category),
            ),
          ],
          LibraryCard(
            title: state.search.query.isEmpty
                ? s.librarySelectedFilters
                : state.search.query,
            description: isPreview
                ? s.libraryPreviewResults
                : s.libraryResultsDescription,
          ),
          for (final plant in page.plants)
            LibraryButton(
              '${plant.displayName(s.localeName)} · ${plant.scientificName}',
              primary: true,
              onPressed: () => onPlantSelected(plant),
            ),
          ..._pageControls(context),
          if (mode == LibraryResultsMode.filtered)
            LibraryButton(s.libraryChangeFilters, onPressed: onFilters),
          LibraryButton(
            mode == LibraryResultsMode.search
                ? s.libraryClearSearch
                : s.libraryClearFilters,
            onPressed: mode == LibraryResultsMode.search
                ? onClearSearch
                : onClearFilters,
          ),
        ],
      );
    }
    return Scaffold(
      backgroundColor: libraryBackground,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (mode != LibraryResultsMode.library) ...[
                      LibraryButton(s.back, onPressed: onBack),
                      const SizedBox(height: 16),
                    ],
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE3F0E4),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          alignment: Alignment.center,
                          child: Image.asset(
                            'assets/library_ui/brand.png',
                            width: 24,
                            height: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'DamPka | ដាំផ្កា',
                                style: libraryText(
                                  context,
                                  13,
                                  color: libraryGreen,
                                  bold: true,
                                ),
                              ),
                              Text(
                                s.libraryTagline,
                                style: libraryText(
                                  context,
                                  13,
                                  color: libraryMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.libraryDiscover,
                      style: libraryText(
                        context,
                        27,
                        bold: true,
                      ).copyWith(height: 1.2),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isPreview ? s.libraryPreviewIntro : s.libraryIntro,
                      style: libraryText(
                        context,
                        14,
                        color: libraryMuted,
                      ).copyWith(height: 1.2),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      key: const ValueKey('open-search'),
                      onPressed: onSearch,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(49),
                        alignment: Alignment.centerLeft,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: libraryBorder),
                        padding: const EdgeInsets.all(14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Row(
                        children: [
                          Image.asset(
                            'assets/library_ui/search.png',
                            width: 22,
                            height: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              state.search.query.isEmpty
                                  ? s.librarySearchHint
                                  : state.search.query,
                              style: libraryText(context, 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.libraryCategory,
                      style: libraryText(context, 13, color: libraryMuted),
                    ),
                    const SizedBox(height: 12),
                    LibraryButton(
                      state.search.category == null
                          ? s.libraryAllCategories
                          : categoryLabel(s, state.search.category),
                      key: const ValueKey('open-categories'),
                      onPressed: onFilters,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.libraryDifficulty,
                      style: libraryText(context, 13, color: libraryMuted),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      key: const ValueKey('open-difficulty'),
                      onPressed: onFilters,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: libraryBorder),
                        minimumSize: const Size.fromHeight(46),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              difficultyLabel(s, state.search.difficulty),
                              style: libraryText(context, 14),
                            ),
                          ),
                          Image.asset(
                            'assets/library_ui/chevron.png',
                            width: 24,
                            height: 24,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      page.hasNoMatches
                          ? s.librarySearchResults
                          : s.libraryBrowsePlants,
                      style: libraryText(context, 18).copyWith(height: 1.2),
                    ),
                    const SizedBox(height: 12),
                    if (page.hasNoMatches) ...[
                      const SizedBox(height: 24),
                      Center(
                        child: Container(
                          width: 88,
                          height: 88,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE3F0E4),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Image.asset(
                            'assets/library_ui/no_results.png',
                            width: 62,
                            height: 62,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.libraryNoMatches,
                        textAlign: TextAlign.center,
                        style: libraryText(context, 20, bold: true),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.libraryNoMatchesHelp,
                        textAlign: TextAlign.center,
                        style: libraryText(context, 14, color: libraryMuted),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: LibraryButton(
                          s.libraryClearFilters,
                          compact: true,
                          primary: true,
                          onPressed: onClearFilters,
                        ),
                      ),
                    ] else ...[
                      if (isPreview) ...[
                        Text(
                          s.libraryDesignPreview,
                          style: libraryText(
                            context,
                            13,
                            bold: true,
                            color: libraryMuted,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth < 330 ? 1 : 2;
                          final width =
                              (constraints.maxWidth - (columns - 1) * 12) /
                              columns;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 16,
                            children: [
                              for (final plant in page.plants)
                                SizedBox(
                                  width: width,
                                  child: _PlantCard(
                                    plant: plant,
                                    illustration: illustrationBuilder?.call(
                                      plant,
                                    ),
                                    onTap: () => onPlantSelected(plant),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      ..._pageControls(context),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: LibraryBottomNavigation(
        selectedIndex: 0,
        onSelected: onTabSelected,
      ),
    );
  }
}

class _PlantCard extends StatelessWidget {
  const _PlantCard({
    required this.plant,
    required this.illustration,
    required this.onTap,
  });
  final PlantSummary plant;
  final Widget? illustration;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 254),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: libraryBorder),
        ),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 136,
                child:
                    illustration ??
                    CataloguePhoto(
                      image: plant.image,
                      label: plant.displayName(s.localeName),
                      fallback: Center(
                        child: Text(
                          s.libraryPhotoUnavailable,
                          textAlign: TextAlign.center,
                          style: libraryText(context, 13, color: libraryMuted),
                        ),
                      ),
                    ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      plant.displayName(s.localeName),
                      style: libraryText(context, 14, bold: true),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      categoryLabel(s, plant.category),
                      style: libraryText(context, 13, color: libraryMuted),
                    ),
                    if (plant.difficulty != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '•  ${difficultyLabel(s, plant.difficulty)}',
                        style: libraryText(
                          context,
                          13,
                          bold: true,
                          color: libraryGreen,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
