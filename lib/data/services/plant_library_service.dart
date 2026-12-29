import 'dart:async';

import '../../platform/plant_library_api.dart';
import '../models/plant_library_exception.dart';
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
    } on PlantLibraryException catch (error) {
      if (_disposed || generation != _generation) return;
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
    _disposed = true;
    _generation++;
    unawaited(_changes.close());
  }
}
