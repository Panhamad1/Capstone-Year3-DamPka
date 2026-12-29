import 'plant_summary.dart';

/// A successful catalogue response. Failed requests must not become empty pages.
class PlantLibraryPage {
  PlantLibraryPage._({
    required List<PlantSummary> plants,
    required this.catalogueAvailable,
    required this.totalMatches,
    required this.limit,
    required this.offset,
    required this.nextOffset,
  }) : plants = List.unmodifiable(plants);

  final List<PlantSummary> plants;
  final bool catalogueAvailable;
  final int totalMatches;
  final int limit;
  final int offset;
  final int? nextOffset;

  bool get isCatalogueEmpty => !catalogueAvailable;

  /// An offset beyond the final page is not a search with no matches.
  bool get hasNoMatches => catalogueAvailable && totalMatches == 0;

  // A session snapshot is complete, so there is no server offset to fetch.
  factory PlantLibraryPage.cached(List<PlantSummary> matches) =>
      PlantLibraryPage._(
        plants: matches,
        catalogueAvailable: true,
        totalMatches: matches.length,
        offset: 0,
        limit: matches.isEmpty ? 1 : matches.length,
        nextOffset: null,
      );

  factory PlantLibraryPage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    if (json['success'] != true || data is! Map<String, dynamic>) {
      throw const FormatException('Invalid catalogue response');
    }
    final rows = data['plants'];
    final available = data['catalogue_available'];
    final total = data['total_matches'];
    final limit = data['limit'];
    final offset = data['offset'];
    final next = data['next_offset'];
    if (rows is! List ||
        available is! bool ||
        total is! int ||
        total < 0 ||
        limit is! int ||
        limit < 1 ||
        limit > 50 ||
        offset is! int ||
        offset < 0 ||
        !data.containsKey('next_offset') ||
        (next != null && next is! int)) {
      throw const FormatException('Invalid catalogue pagination');
    }
    final remaining = total > offset ? total - offset : 0;
    final expectedLength = remaining < limit ? remaining : limit;
    final expectedNext = remaining > limit ? offset + limit : null;
    if ((!available && total != 0) ||
        rows.length != expectedLength ||
        next != expectedNext) {
      throw const FormatException('Inconsistent catalogue pagination');
    }
    final plants = <PlantSummary>[];
    for (final row in rows) {
      if (row is! Map<String, dynamic>) {
        throw const FormatException('Invalid catalogue plant');
      }
      final plant = PlantSummary.fromJson(row);
      if (plants.isNotEmpty &&
          plants.last.plantId.compareTo(plant.plantId) >= 0) {
        throw const FormatException('Invalid catalogue ordering');
      }
      plants.add(plant);
    }
    return PlantLibraryPage._(
      plants: plants,
      catalogueAvailable: available,
      totalMatches: total,
      limit: limit,
      offset: offset,
      nextOffset: next as int?,
    );
  }
}
