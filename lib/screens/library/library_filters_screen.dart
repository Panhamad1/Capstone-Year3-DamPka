import 'package:flutter/material.dart';

import '../../data/models/plant_library_state.dart';
import '../../l10n/app_localizations.dart';
import 'library_widgets.dart';

class LibraryFiltersScreen extends StatefulWidget {
  const LibraryFiltersScreen({
    super.key,
    required this.initialSearch,
    required this.onBack,
    required this.onApply,
  });
  final PlantLibrarySearch initialSearch;
  final VoidCallback onBack;
  final ValueChanged<PlantLibrarySearch> onApply;
  @override
  State<LibraryFiltersScreen> createState() => _LibraryFiltersScreenState();
}

class _LibraryFiltersScreenState extends State<LibraryFiltersScreen> {
  late String? _category = widget.initialSearch.category;
  late String? _difficulty = widget.initialSearch.difficulty;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return LibraryFormPage(
      title: s.libraryFiltersTitle,
      onBack: widget.onBack,
      bottomAction: LibraryButton(
        s.libraryApplyFilters,
        primary: true,
        onPressed: () => widget.onApply(
          PlantLibrarySearch(
            query: widget.initialSearch.query,
            category: _category,
            difficulty: _difficulty,
            limit: widget.initialSearch.limit,
          ),
        ),
      ),
      children: [
        LibrarySelectionCard(
          label: s.libraryDifficulty,
          value: difficultyLabel(s, _difficulty),
        ),
        LibrarySelectionCard(
          label: s.libraryCategory,
          value: categoryLabel(s, _category),
        ),
        LibraryCard(
          title: s.libraryFilterPlants,
          description: s.libraryFilterHelp,
        ),
        for (final category in <String?>[
          null,
          'Balcony (edible / herb)',
          'Balcony (flowers/vines)',
          'Indoor (on floor)',
          'Indoor (on table)',
          'Other',
        ])
          LibraryButton(
            categoryLabel(s, category),
            key: ValueKey('category:$category'),
            selected: _category == category,
            onPressed: () => setState(() => _category = category),
          ),
        for (final difficulty in <String?>[null, 'Easy', 'Medium', 'Hard'])
          LibraryButton(
            difficultyLabel(s, difficulty),
            key: ValueKey('difficulty:$difficulty'),
            selected: _difficulty == difficulty,
            onPressed: () => setState(() => _difficulty = difficulty),
          ),
      ],
    );
  }
}
