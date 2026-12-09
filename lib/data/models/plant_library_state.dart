import 'plant_library_exception.dart';
import 'plant_library_page.dart';

enum PlantLibraryStatus {
  idle,
  loading,
  results,
  emptyCatalogue,
  noMatches,
  error,
}

/// One submitted search. Search/filter changes always start at offset zero.
class PlantLibrarySearch {
  const PlantLibrarySearch({
    this.query = '',
    this.category,
    this.difficulty,
    this.limit = 20,
  });

  final String query;
  final String? category;
  final String? difficulty;
  final int limit;
}

/// Immutable snapshot for a future screen. Text translation belongs in the UI.
class PlantLibraryState {
  const PlantLibraryState({
    required this.status,
    required this.search,
    this.page,
    this.error,
  });

  final PlantLibraryStatus status;
  final PlantLibrarySearch search;
  final PlantLibraryPage? page;
  final PlantLibraryException? error;
}
