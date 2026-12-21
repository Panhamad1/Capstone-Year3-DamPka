import 'dart:async';

import '../../platform/plant_library_api.dart';
import '../models/plant_library_exception.dart';
import '../models/plant_library_state.dart';

/// Public catalogue loading logic, with no dependency on Flutter or Telegram.
/// Searches start at page one; page controls keep the active filters.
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
  int _offset = 0;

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
    return _load(_state.search, offset: _offset);
  }

  Future<void> nextPage() {
    final offset = _state.page?.nextOffset;
    return offset == null
        ? Future.value()
        : _load(_state.search, offset: offset);
  }

  Future<void> previousPage() {
    final page = _state.page;
    if (page == null || page.offset == 0) return Future.value();
    final offset = page.offset - page.limit;
    return _load(_state.search, offset: offset < 0 ? 0 : offset);
  }

  /// Recheck the current search, starting from its first page again.
  Future<void> refresh() => _reload();

  Future<void> _reload() {
    _ensureOpen();
    if (_state.status == PlantLibraryStatus.idle) return Future.value();
    return _load(_state.search);
  }

  Future<void> _load(PlantLibrarySearch search, {int offset = 0}) async {
    _ensureOpen();
    final generation = ++_generation;
    _offset = offset;
    _publish(
      PlantLibraryState(status: PlantLibraryStatus.loading, search: search),
    );
    try {
      final page = await _api.listPlants(
        query: search.query,
        category: search.category,
        difficulty: search.difficulty,
        limit: search.limit,
        offset: offset,
      );
      if (_disposed || generation != _generation) return;
      _publish(
        PlantLibraryState(
          status: page.isCatalogueEmpty
              ? PlantLibraryStatus.emptyCatalogue
              : page.hasNoMatches
              ? PlantLibraryStatus.noMatches
              : PlantLibraryStatus.results,
          search: search,
          page: page,
        ),
      );
    } on PlantLibraryException catch (error) {
      if (_disposed || generation != _generation) return;
      _publish(
        PlantLibraryState(
          status: PlantLibraryStatus.error,
          search: search,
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
