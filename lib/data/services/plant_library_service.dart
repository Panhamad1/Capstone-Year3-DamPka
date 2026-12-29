import 'dart:async';

import '../../platform/plant_library_api.dart';
import '../models/plant_library_exception.dart';
import '../models/plant_details_preview_data.dart';
import '../models/plant_summary.dart';
import '../models/plant_library_page.dart';
import '../models/plant_library_state.dart';

/// Public catalogue loading logic, with no dependency on Flutter or Telegram.
/// Deliver the first page immediately, then append the rest of this search.
class PlantLibraryService {
  PlantLibraryService({required this._api});

  /// The caller owns the adapter's HTTP client and closes it separately.
  final PlantLibraryApi _api;
  final _changes = StreamController<PlantLibraryState>.broadcast();
  PlantLibraryState _state = const PlantLibraryState(
    status: PlantLibraryStatus.idle,
    search: PlantLibrarySearch(),
  );
  // Public information only. Never persist garden data or Telegram credentials.
  List<PlantSummary> _catalogue = const [];
  final _profiles = <String, PlantDetailsPreviewData>{};
  bool _offline(PlantLibraryException e) =>
      e.code == 'network_error' || e.code == 'network_timeout';

  Future<({PlantDetailsPreviewData? data, bool cached})> details(
    String id,
  ) async {
    try {
      final data = await _api.getPlantDetails(id);
      _profiles.remove(id);
      if (!_disposed && data != null) {
        if (_profiles.length >= 30) _profiles.remove(_profiles.keys.first);
        _profiles[id] = data;
      }
      return (data: data, cached: false);
    } on PlantLibraryException catch (e) {
      if (_offline(e) && _profiles.containsKey(id)) {
        return (data: _profiles[id], cached: true);
      }
      _profiles.remove(id);
      rethrow;
    }
  }

  int _generation = 0;
  bool _disposed = false;

  PlantLibraryState get state => _state;

  /// Read [state] for the initial snapshot, then subscribe for later snapshots.
  Stream<PlantLibraryState> get changes => _changes.stream;

  /// Submit the complete search/filter selection. No automatic retries/debounce.
  Future<void> search({
    String query = '',
    String? category,
    String? difficulty,
    int limit = 20,
  }) => _load(
    PlantLibrarySearch(
      query: query.trim(),
      category: category,
      difficulty: difficulty,
      limit: limit,
    ),
  );

  /// Retry the current search without losing the submitted text or filters.
  Future<void> retry() {
    _ensureOpen();
    if (_state.status == PlantLibraryStatus.idle) return Future.value();
    if (_state.page?.nextOffset != null) {
      if (_state.error == null) return Future.value();
      if (_state.error!.code != 'invalid_response') {
        return _load(_state.search, partial: _state);
      }
    }
    return _load(_state.search);
  }

  /// Recheck the current search, starting from its first page again.
  Future<void> refresh() {
    _ensureOpen();
    if (_state.status == PlantLibraryStatus.idle) return Future.value();
    return _load(_state.search);
  }

  Future<void> _load(
    PlantLibrarySearch search, {
    PlantLibraryState? partial,
  }) async {
    _ensureOpen();
    final generation = ++_generation;
    var last = partial?.page;
    var plants = partial?.plants;
    _publish(
      PlantLibraryState(
        status: last == null
            ? PlantLibraryStatus.loading
            : PlantLibraryStatus.results,
        search: search,
        page: last,
        plants: plants,
      ),
    );
    try {
      do {
        final page = await _api.listPlants(
          query: search.query,
          category: search.category,
          difficulty: search.difficulty,
          limit: search.limit,
          offset: last?.nextOffset ?? 0,
        );
        if (_disposed || generation != _generation) return;
        // A changing catalogue must not silently duplicate or skip a plant.
        if (last != null &&
            (last.totalMatches != page.totalMatches ||
                last.plants.last.plantId.compareTo(page.plants.first.plantId) >=
                    0)) {
          throw const PlantLibraryException('invalid_response');
        }
        plants = plants == null
            ? page.plants
            : List.unmodifiable([...plants, ...page.plants]);
        last = page;
        _publish(
          PlantLibraryState(
            status: page.isCatalogueEmpty
                ? PlantLibraryStatus.emptyCatalogue
                : page.hasNoMatches
                ? PlantLibraryStatus.noMatches
                : PlantLibraryStatus.results,
            search: search,
            page: page,
            plants: plants,
          ),
        );
      } while (last.nextOffset != null);
      if (search.query.isEmpty &&
          search.category == null &&
          search.difficulty == null) {
        _catalogue = plants;
        _profiles.removeWhere(
          (id, _) => !_catalogue.any((p) => p.plantId == id),
        );
      }
    } on PlantLibraryException catch (error) {
      if (_disposed || generation != _generation) return;
      if (last == null && _offline(error) && _catalogue.isNotEmpty) {
        final q = search.query.toLowerCase();
        final matches = _catalogue
            .where(
              (p) =>
                  (search.category == null || p.category == search.category) &&
                  (search.difficulty == null ||
                      p.difficulty == search.difficulty) &&
                  [
                    p.commonName,
                    p.scientificName,
                    p.khmerName,
                    p.acceptedNameOrAlias,
                  ].whereType<String>().any(
                    (name) => name.toLowerCase().contains(q),
                  ),
            )
            .toList();
        _publish(
          PlantLibraryState(
            status: matches.isEmpty
                ? PlantLibraryStatus.noMatches
                : PlantLibraryStatus.results,
            search: search,
            page: PlantLibraryPage.cached(matches),
            cached: true,
            error: error,
          ),
        );
        return;
      }
      _publish(
        PlantLibraryState(
          status: last == null
              ? PlantLibraryStatus.error
              : PlantLibraryStatus.results,
          search: search,
          page: last,
          plants: plants,
          error: error,
        ),
      );
    }
  }

  void _publish(PlantLibraryState state) {
    _state = state;
    _changes.add(state);
  }

  void _ensureOpen() {
    if (_disposed) throw StateError('Plant Library service is disposed');
  }

  /// Ignore all late responses. This does not cancel in-flight HTTP requests.
  void dispose() {
    if (_disposed) return;
    _catalogue = const [];
    _profiles.clear();
    _disposed = true;
    _generation++;
    unawaited(_changes.close());
  }
}
