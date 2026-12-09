// Local-only: flutter run -d chrome -t tool/library_preview.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/plant_library_state.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';
import 'package:smart_plant_companion/data/services/plant_library_service.dart';
import 'package:smart_plant_companion/platform/plant_library_api.dart';
import 'package:smart_plant_companion/screens/library/library_status_screen.dart';
import 'package:smart_plant_companion/screens/library/library_results_screen.dart';
import 'package:smart_plant_companion/screens/library/library_search_screen.dart';
import 'package:smart_plant_companion/screens/library/library_filters_screen.dart';

import 'library_mock_catalogue.dart';
import 'localized_preview.dart';
import 'plant_details_mock.dart';

import 'package:smart_plant_companion/screens/library/plant_details_screen.dart';
import 'package:smart_plant_companion/screens/library/garden_setup_flow.dart';
import 'package:smart_plant_companion/screens/library/garden_preview_screen.dart';
import 'package:smart_plant_companion/data/services/garden_setup_service.dart';

import 'garden_setup_mock.dart';
import 'my_garden_mock.dart';

import 'package:smart_plant_companion/data/services/my_garden_service.dart';
import 'package:smart_plant_companion/data/models/care_tracker_data.dart';
import 'package:smart_plant_companion/data/models/my_garden_state.dart';
import 'package:smart_plant_companion/data/services/care_tracker_service.dart';

void main() => runApp(const LocalizedPreview(child: LibraryPreview()));

/// Original Figma art, supplied only by this development preview.
Widget libraryPreviewIllustration(PlantSummary plant) {
  final art = switch (plant.plantId) {
    'PLANT-001' => ('pothos', const Color(0xFFE4F0E1)),
    'PLANT-002' => ('snake_plant', const Color(0xFFEBF0DD)),
    'PLANT-006' => ('mint', const Color(0xFFE2F1E6)),
    'PLANT-030' => ('chili', const Color(0xFFF6EBDD)),
    _ => throw StateError('No illustration for this mock plant'),
  };
  return Container(
    color: art.$2,
    alignment: Alignment.center,
    child: Image.asset(
      'assets/library_ui/${art.$1}.png',
      width: 120,
      height: 120,
    ),
  );
}

class LibraryPreview extends StatefulWidget {
  const LibraryPreview({super.key});
  @override
  State<LibraryPreview> createState() => _LibraryPreviewState();
}

class _LibraryPreviewState extends State<LibraryPreview> {
  final _gardenStore = MockGardenSetupStore();
  late final _gardenService = GardenSetupService(_gardenStore);
  late final _careTracker = CareTrackerService(
    writeOutcome: () async {
      final outcome = _gardenStore.outcome;
      await Future<void>.delayed(const Duration(milliseconds: 250));
      return switch (outcome) {
        MockGardenSaveOutcome.success => CareWriteOutcome.success,
        MockGardenSaveOutcome.failure => CareWriteOutcome.failure,
        MockGardenSaveOutcome.lostResponse => CareWriteOutcome.lostResponse,
        MockGardenSaveOutcome.expired => CareWriteOutcome.expired,
      };
    },
  );
  late final _gardenSource = MockMyGardenSource(
    _gardenStore,
    project: (entries) {
      try {
        return _careTracker.project(entries);
      } on CareTrackerException catch (e) {
        throw MyGardenReadException(
          e.failure == CareFailure.expired
              ? MyGardenReadFailure.sessionRequired
              : MyGardenReadFailure.forbidden,
        );
      }
    },
  );
  late final _myGardenService = MyGardenService(source: _gardenSource);
  late final http.Client _client;
  late final PlantLibraryService _service;
  late final Stream<PlantLibraryState> _updates;
  final _navigator = GlobalKey<NavigatorState>();
  Completer<http.Response>? _pending;
  Map<String, dynamic>? _pendingBody;
  bool _showLibrary = true;
  bool _examples = false;

  http.Response _exampleResponse(Map<String, dynamic> body) => http.Response(
    jsonEncode(libraryMockResponse(body)),
    200,
    headers: {'content-type': 'application/json'},
  );

  @override
  void initState() {
    super.initState();
    _client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (_examples) return _exampleResponse(body);
      final previous = _pending;
      if (previous != null && !previous.isCompleted) {
        previous.complete(http.Response('Superseded mock', 503));
      }
      final pending = Completer<http.Response>();
      setState(() {
        _pending = pending;
        _pendingBody = body;
      });
      return pending.future;
    });
    _service = PlantLibraryService(
      api: PlantLibraryApi(client: _client, timeout: const Duration(days: 1)),
    );
    _updates = _service.changes;
    unawaited(_service.search());
  }

  void _reply({required bool error, bool examples = false}) {
    final pending = _pending;
    if (pending == null || pending.isCompleted) return;
    final body = _pendingBody!;
    setState(() {
      _pending = null;
      if (examples) _examples = true;
    });
    pending.complete(
      error
          ? http.Response('Synthetic failure', 503)
          : examples
          ? _exampleResponse(body)
          : http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'plants': [],
                  'catalogue_available': false,
                  'total_matches': 0,
                  'limit': body['limit'],
                  'offset': body['offset'],
                  'next_offset': null,
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            ),
    );
  }

  void _request(PlantLibrarySearch search) => unawaited(
    _service.search(
      query: search.query,
      category: search.category,
      difficulty: search.difficulty,
      limit: search.limit,
    ),
  );

  void _openSearch(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (routeContext) => LibrarySearchScreen(
          initialQuery: _service.state.search.query,
          onBack: () => Navigator.of(routeContext).pop(),
          onSearch: (query) {
            final current = _service.state.search;
            _request(
              PlantLibrarySearch(
                query: query,
                category: current.category,
                difficulty: current.difficulty,
              ),
            );
            Navigator.of(routeContext).push<void>(
              MaterialPageRoute(
                builder: (c) => _view(c, LibraryResultsMode.search),
              ),
            );
          },
          onFilters: (query) => _openFilters(routeContext, query: query),
        ),
      ),
    );
  }

  void _openFilters(BuildContext context, {String? query}) {
    final current = _service.state.search;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (routeContext) => LibraryFiltersScreen(
          initialSearch: PlantLibrarySearch(
            query: query ?? current.query,
            category: current.category,
            difficulty: current.difficulty,
          ),
          onBack: () => Navigator.of(routeContext).pop(),
          onApply: (selection) {
            _request(selection);
            Navigator.of(routeContext).push<void>(
              MaterialPageRoute(
                builder: (c) => _view(c, LibraryResultsMode.filtered),
              ),
            );
          },
        ),
      ),
    );
  }

  void _back(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _showLibrary = false);
    _reply(error: true);
  }

  void _clear(BuildContext context, {required bool search}) {
    final current = _service.state.search;
    _request(
      PlantLibrarySearch(
        query: search ? '' : current.query,
        category: search ? current.category : null,
        difficulty: search ? current.difficulty : null,
      ),
    );
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Widget _view(BuildContext context, LibraryResultsMode mode) =>
      StreamBuilder<PlantLibraryState>(
        stream: _updates,
        initialData: _service.state,
        builder: (context, snapshot) {
          final state = snapshot.data ?? _service.state;
          if (state.status == PlantLibraryStatus.results ||
              state.status == PlantLibraryStatus.noMatches) {
            return LibraryResultsScreen(
              state: state,
              mode: mode,
              isPreview: true,
              illustrationBuilder: libraryPreviewIllustration,
              onBack: () => _back(context),
              onSearch: () => _openSearch(context),
              onFilters: () =>
                  mode == LibraryResultsMode.filtered &&
                      Navigator.of(context).canPop()
                  ? Navigator.of(context).pop()
                  : _openFilters(context),
              onClearSearch: () => _clear(context, search: true),
              onClearFilters: () => _clear(context, search: false),
              onPlantSelected: (plant) => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => PlantDetailsScreen(
                    data: mockPlantDetails(plant),
                    onPreviewAdd: () => _openGardenSetup(context, plant),
                  ),
                ),
              ),
              onTabSelected: (tab) {
                if (tab == 0) {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  return;
                }
                if (tab == 1) {
                  _openMockGarden(context);
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Preview only: this section is not connected.',
                    ),
                  ),
                );
              },
            );
          }
          return LibraryStatusScreen(
            state: switch (state.status) {
              PlantLibraryStatus.emptyCatalogue => LibraryMessageState.empty,
              PlantLibraryStatus.error => LibraryMessageState.error,
              _ => LibraryMessageState.loading,
            },
            onBack: () => _back(context),
            onRefresh: () => unawaited(_service.refresh()),
            onRetry: () => unawaited(_service.retry()),
          );
        },
      );

  @override
  void dispose() {
    _careTracker.dispose();
    _myGardenService.dispose();
    _gardenSource.dispose();
    _service.dispose();
    final pending = _pending;
    if (pending != null && !pending.isCompleted) {
      pending.complete(http.Response('Preview closed', 503));
    }
    _client.close();
    super.dispose();
  }

  Widget _mockGarden(BuildContext context) => GardenPreviewScreen(
    entries: _gardenStore.entries,
    service: _myGardenService,
    tracker: _careTracker,
    onLibrary: () => Navigator.of(context).popUntil((route) => route.isFirst),
  );

  void _openMockGarden(BuildContext context) =>
      Navigator.of(context).push<void>(MaterialPageRoute(builder: _mockGarden));

  void _openGardenSetup(BuildContext context, PlantSummary plant) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (routeContext) => GardenSetupFlow(
          details: mockPlantDetails(plant),
          service: _gardenService,
          onSaved: (_) {
            setState(() => _gardenSource.select(MockGardenView.saved));
            Navigator.of(routeContext).pushReplacement<void, void>(
              MaterialPageRoute(builder: _mockGarden),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(8),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('LIBRARY PREVIEW — fake responses only'),
            OutlinedButton(
              onPressed: () => _navigator.currentState?.push<void>(
                MaterialPageRoute(builder: _mockGarden),
              ),
              child: const Text('Open My Garden'),
            ),
            DropdownButton<MockGardenView>(
              value: _gardenSource.view,
              items: [
                for (final view in MockGardenView.values)
                  DropdownMenuItem(
                    value: view,
                    child: Text('Garden view: ${view.name}'),
                  ),
              ],
              onChanged: (view) {
                if (view == null) return;
                setState(() => _gardenSource.select(view));
                _careTracker.setAccess(
                  view == MockGardenView.expired
                      ? CareTrackerAccess.expired
                      : view == MockGardenView.forbidden
                      ? CareTrackerAccess.forbidden
                      : CareTrackerAccess.active,
                );
                unawaited(_myGardenService.load());
              },
            ),
            DropdownButton<MockGardenSaveOutcome>(
              value: _gardenStore.outcome,
              items: [
                for (final outcome in MockGardenSaveOutcome.values)
                  DropdownMenuItem(
                    value: outcome,
                    child: Text('Garden save: ${outcome.name}'),
                  ),
              ],
              onChanged: (outcome) {
                if (outcome != null) {
                  setState(() => _gardenStore.outcome = outcome);
                }
              },
            ),
            for (final (label, error, examples) in [
              ('Reply: empty catalogue', false, false),
              ('Reply: error', true, false),
              ('Reply: design examples', false, true),
            ])
              OutlinedButton(
                onPressed: _showLibrary && _pending != null
                    ? () => _reply(error: error, examples: examples)
                    : null,
                child: Text(label),
              ),
          ],
        ),
      ),
      Expanded(
        child: !_showLibrary
            ? Center(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() => _showLibrary = true);
                    unawaited(_service.search());
                  },
                  child: const Text('Open Library preview'),
                ),
              )
            : Navigator(
                key: _navigator,
                onGenerateRoute: (_) => MaterialPageRoute(
                  builder: (context) =>
                      _view(context, LibraryResultsMode.library),
                ),
              ),
      ),
    ],
  );
}
