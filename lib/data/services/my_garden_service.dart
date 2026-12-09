import 'dart:async';

import '../models/my_garden_state.dart';

abstract interface class MyGardenSource {
  Future<List<MyGardenEntry>> load();
}

/// Pure Dart read state. No credentials, backend schema or endpoint assumptions.
class MyGardenService {
  MyGardenService({required this.source, DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _state = MyGardenState(status: MyGardenStatus.loading, today: _now());
  }
  final MyGardenSource source;
  final DateTime Function() _now;
  final _changes = StreamController<MyGardenState>.broadcast();
  late MyGardenState _state;
  int _generation = 0;
  bool _disposed = false;
  MyGardenState get state => _state;
  Stream<MyGardenState> get changes => _changes.stream;

  Future<void> load() async {
    if (_disposed) throw StateError('My Garden service is disposed');
    final generation = ++_generation;
    _publish(MyGardenStatus.loading);
    try {
      final entries = await source.load();
      if (_disposed || generation != _generation) return;
      if (entries.map((entry) => entry.id).toSet().length != entries.length) {
        throw const FormatException('Duplicate garden entry IDs');
      }
      final today = _now();
      // Validate reminder dates before exposing a partially usable snapshot.
      for (final entry in entries) {
        entry.dueOn(today);
      }
      _state = MyGardenState(
        status: MyGardenStatus.ready,
        today: today,
        entries: entries,
      );
      _changes.add(_state);
    } on MyGardenReadException catch (error) {
      if (_disposed || generation != _generation) return;
      _publish(switch (error.failure) {
        MyGardenReadFailure.unavailable => MyGardenStatus.error,
        MyGardenReadFailure.sessionRequired => MyGardenStatus.sessionRequired,
        MyGardenReadFailure.forbidden => MyGardenStatus.forbidden,
      });
    } catch (_) {
      if (!_disposed && generation == _generation) {
        _publish(MyGardenStatus.error);
      }
    }
  }

  /// A session lock also invalidates any older in-flight response.
  void lock() {
    if (_disposed) return;
    _generation++;
    _publish(MyGardenStatus.sessionRequired);
  }

  void _publish(MyGardenStatus status) {
    _state = MyGardenState(status: status, today: _now());
    _changes.add(_state);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _generation++;
    unawaited(_changes.close());
  }
}
