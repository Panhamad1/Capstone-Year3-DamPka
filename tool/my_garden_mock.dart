import 'dart:async';

import 'package:smart_plant_companion/data/models/garden_setup_draft.dart';
import 'package:smart_plant_companion/data/models/my_garden_state.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';
import 'package:smart_plant_companion/data/services/my_garden_service.dart';

import 'garden_setup_mock.dart';
import 'library_mock_catalogue.dart';
import 'plant_details_mock.dart';

enum MockGardenView {
  saved,
  samples,
  empty,
  loading,
  error,
  expired,
  forbidden,
}

/// Reversible display scenarios. Never clears or seeds the add-flow store.
class MockMyGardenSource implements MyGardenSource {
  MockMyGardenSource(this.store, {DateTime Function()? now, this.project})
    : _now = now ?? DateTime.now;
  final MockGardenSetupStore store;
  final List<MyGardenEntry> Function(List<MyGardenEntry>)? project;
  final DateTime Function() _now;
  MockGardenView _view = MockGardenView.saved;
  Completer<List<MyGardenEntry>>? _held;
  MockGardenView get view => _view;

  void select(MockGardenView view) {
    _view = view;
    _release();
  }

  void _release() {
    final held = _held;
    _held = null;
    if (held != null && !held.isCompleted) {
      held.completeError(
        const MyGardenReadException(MyGardenReadFailure.unavailable),
      );
    }
  }

  @override
  Future<List<MyGardenEntry>> load() async {
    _release();
    final view = _view;
    if (view == MockGardenView.loading) {
      final held = Completer<List<MyGardenEntry>>();
      _held = held;
      return held.future;
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final List<MyGardenEntry> entries = switch (view) {
      MockGardenView.saved =>
        store.entries
            .map((receipt) => MyGardenEntry(receipt: receipt))
            .toList(),
      MockGardenView.samples => mockGardenSamples(_now()),
      MockGardenView.empty => [],
      MockGardenView.expired => throw const MyGardenReadException(
        MyGardenReadFailure.sessionRequired,
      ),
      MockGardenView.forbidden => throw const MyGardenReadException(
        MyGardenReadFailure.forbidden,
      ),
      _ => throw const MyGardenReadException(MyGardenReadFailure.unavailable),
    };
    return project?.call(entries) ?? entries;
  }

  void dispose() => _release();
}

/// Two Figma examples in a synthetic account. Dates are relative so the
/// personal three-day check is due today; no botanical advice is asserted.
List<MyGardenEntry> mockGardenSamples(DateTime today) {
  final day = gardenDay(today);
  return [
    for (final (id, index, nickname, interval) in [
      ('sample-garden-chili', 3, 'Balcony Chili', 3),
      ('sample-garden-mint', 2, 'Kitchen Mint', null),
    ])
      MyGardenEntry(
        receipt: GardenSetupReceipt(
          entryId: id,
          draft: GardenSetupDraft(
            details: mockPlantDetails(
              PlantSummary.fromJson(libraryMockPlants[index]),
            ),
            nickname: nickname,
            startDate: interval == null ? day : gardenAddDays(day, -interval),
            stage: mockPlantDetails(
              PlantSummary.fromJson(libraryMockPlants[index]),
            ).applicableStages.first,
            conditions: const {},
            checkIntervalDays: interval,
          ),
        ),
      ),
  ];
}
