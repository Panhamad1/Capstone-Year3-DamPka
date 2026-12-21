// Local-only: flutter run -d chrome -t tool/library_preview.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_plant_companion/data/models/plant_library_state.dart';
import 'package:smart_plant_companion/data/models/plant_details_preview_data.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/data/services/plant_library_service.dart';
import 'package:smart_plant_companion/platform/plant_library_api.dart';
import 'package:smart_plant_companion/platform/session_api.dart';
import 'package:smart_plant_companion/screens/garden/private_care_tracker_view.dart';
import 'package:smart_plant_companion/screens/garden/private_reminders_view.dart';
import 'package:smart_plant_companion/screens/info/info_screen.dart';
import 'package:smart_plant_companion/screens/info/private_account_view.dart';
import 'package:smart_plant_companion/screens/garden/private_photo_journal_view.dart';
import 'package:smart_plant_companion/platform/garden_photo_picker.dart';
import 'package:smart_plant_companion/platform/tutorial_link.dart';
import 'package:smart_plant_companion/screens/garden/private_care_history_view.dart';
import 'package:smart_plant_companion/data/models/garden_setup_draft.dart';
import 'package:smart_plant_companion/data/models/session_exception.dart';
import 'package:smart_plant_companion/screens/library/library_status_screen.dart';
import 'package:smart_plant_companion/screens/library/library_results_screen.dart';
import 'package:smart_plant_companion/screens/library/library_search_screen.dart';
import 'package:smart_plant_companion/screens/library/library_filters_screen.dart';
import 'package:smart_plant_companion/screens/library/library_widgets.dart';

import 'library_mock_catalogue.dart';
import 'localized_preview.dart';
import 'staging_capstone_preview.dart';
import 'plant_details_mock.dart';

import 'package:smart_plant_companion/screens/library/plant_details_screen.dart';
import 'package:smart_plant_companion/screens/library/garden_setup_flow.dart';
import 'package:smart_plant_companion/screens/library/garden_preview_screen.dart';
import 'package:smart_plant_companion/screens/garden/my_garden_view.dart';
import 'package:smart_plant_companion/data/services/garden_setup_service.dart';

import 'garden_setup_mock.dart';
import 'my_garden_mock.dart';

import 'package:smart_plant_companion/data/services/my_garden_service.dart';
import 'package:smart_plant_companion/data/models/care_tracker_data.dart';
import 'package:smart_plant_companion/data/models/my_garden_state.dart';
import 'package:smart_plant_companion/data/services/care_tracker_service.dart';

void main() => runApp(
  const LocalizedPreview(
    child: _useStaging ? StagingCapstonePreview() : LibraryPreview(),
  ),
);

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
  late final PlantLibraryApi _api;
  late final PlantLibraryService _service;
  GardenSetupService? _stagingGardenService;
  MyGardenService? _stagingGardenReader;
  _StagingGardenStore? _stagingStore;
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
    if (_useStaging) {
      _client = http.Client();
      _api = PlantLibraryApi(
        client: _client,
        functionsBaseUrl: Uri.parse('http://127.0.0.1:8000/'),
        allowLocalPreview: true,
      );
      unawaited(_loadStagingGardenSession());
    } else {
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
      _api = PlantLibraryApi(client: _client, timeout: const Duration(days: 1));
    }
    _service = PlantLibraryService(api: _api);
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

  Widget _view(
    BuildContext context,
    LibraryResultsMode mode,
  ) => StreamBuilder<PlantLibraryState>(
    stream: _updates,
    initialData: _service.state,
    builder: (context, snapshot) {
      final state = snapshot.data ?? _service.state;
      if (state.status == PlantLibraryStatus.results ||
          state.status == PlantLibraryStatus.noMatches) {
        return LibraryResultsScreen(
          state: state,
          mode: mode,
          isPreview: !_useStaging,
          onNextPage: () => unawaited(_service.nextPage()),
          onPreviousPage: () => unawaited(_service.previousPage()),
          illustrationBuilder: _useStaging ? null : libraryPreviewIllustration,
          onBack: () => _back(context),
          onSearch: () => _openSearch(context),
          onFilters: () =>
              mode == LibraryResultsMode.filtered &&
                  Navigator.of(context).canPop()
              ? Navigator.of(context).pop()
              : _openFilters(context),
          onClearSearch: () => _clear(context, search: true),
          onClearFilters: () => _clear(context, search: false),
          onPlantSelected: (plant) {
            if (_useStaging) {
              _openStagingDetails(context, plant.plantId);
              return;
            }
            Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => PlantDetailsScreen(
                  data: mockPlantDetails(plant),
                  onPreviewAdd: () => _openGardenSetup(context, plant),
                ),
              ),
            );
          },
          onTabSelected: (tab) {
            if (tab == 0) {
              Navigator.of(context).popUntil((r) => r.isFirst);
              return;
            }
            if (tab == 1) {
              if (_useStaging) {
                _openStagingGarden(Navigator.of(context));
              } else {
                _openMockGarden(context);
              }
              return;
            }
            if (_useStaging) {
              _openStagingTab(Navigator.of(context), tab);
              return;
            }
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Preview only: this section is not connected.'),
              ),
            );
          },
        );
      }
      final status = LibraryStatusScreen(
        state: switch (state.status) {
          PlantLibraryStatus.emptyCatalogue => LibraryMessageState.empty,
          PlantLibraryStatus.error => LibraryMessageState.error,
          _ => LibraryMessageState.loading,
        },
        onBack: () => _back(context),
        onRefresh: () => unawaited(_service.refresh()),
        onRetry: () => unawaited(_service.retry()),
      );
      return _useStaging
          ? Scaffold(
              body: status,
              bottomNavigationBar: LibraryBottomNavigation(
                selectedIndex: 0,
                onSelected: (tab) =>
                    _openStagingTab(Navigator.of(context), tab),
              ),
            )
          : status;
    },
  );

  Future<void> _loadStagingGardenSession() async {
    final base = Uri.parse('http://127.0.0.1:7357/');
    if (Uri.base.scheme != base.scheme ||
        Uri.base.host != base.host ||
        Uri.base.port != base.port) {
      return;
    }
    try {
      final response = await _client.get(base.resolve('__dampka_test_session'));
      final token = response.body;
      if (!mounted ||
          response.statusCode != 200 ||
          token.length != 43 ||
          !RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(token)) {
        return;
      }
      final api = SessionApi(client: _client, functionsBaseUrl: base);
      final source = _StagingGardenStore(api, token);
      setState(() {
        _stagingGardenService = GardenSetupService(source);
        _stagingGardenReader = MyGardenService(source: source);
        _stagingStore = source;
      });
    } on http.ClientException {
      // The plain catalogue preview has no private test session.
    }
  }

  void _openStagingGarden(NavigatorState navigator) {
    final reader = _stagingGardenReader;
    if (reader == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).myGardenStagingSessionHelp,
          ),
        ),
      );
      return;
    }
    navigator.push<void>(
      MaterialPageRoute(
        builder: (context) {
          final strings = AppLocalizations.of(context);
          void notice(String message) =>
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(message)));
          return MyGardenView(
            service: reader,
            summaryOnly: true,
            savedReminders: true,
            onLibrary: () => navigator.popUntil((route) => route.isFirst),
            onEntrySelected: (entry) async {
              await _openStagingTracker(navigator, entry.id);
              if (mounted) unawaited(reader.load());
            },
            onReminders: () => _openStagingTab(navigator, 2),
            onInfo: () => _openStagingTab(navigator, 3),
            onSignIn: () => notice(strings.myGardenStagingSessionHelp),
          );
        },
      ),
    );
  }

  Future<void> _openStagingTracker(
    NavigatorState navigator,
    String entryId, {
    String? recordTaskId,
  }) {
    final store = _stagingStore!;
    return navigator.push<void>(
      MaterialPageRoute(
        builder: (trackerContext) => PrivateCareTrackerView(
          recordTaskId: recordTaskId,
          onDeleted: () => navigator.pop(),
          onPlantInfo: (data) =>
              _openStagingDetails(trackerContext, data.entry.plantId),
          onHistory: (data) => navigator.push<void>(
            MaterialPageRoute(
              builder: (_) => PrivateCareHistoryView(
                name: data.entry.displayName,
                load: (offset) => store._api.getGardenHistory(
                  store._token,
                  entryId,
                  offset: offset,
                ),
              ),
            ),
          ),
          onPhotos: (data) => navigator.push<void>(
            MaterialPageRoute(
              builder: (_) => PrivatePhotoJournalView(
                entryId: entryId,
                name: data.entry.displayName,
                load: (offset) => store._api.listGardenPhotos(
                  store._token,
                  entryId,
                  offset: offset,
                ),
                image: (id) =>
                    store._api.getGardenPhoto(store._token, entryId, id),
                upload: (upload) =>
                    store._api.uploadGardenPhoto(store._token, upload),
                remove: (id, operation) => store._api.deleteGardenPhoto(
                  store._token,
                  entryId,
                  id,
                  operation,
                ),
                pick: pickGardenPhoto,
              ),
            ),
          ),
          change: (change) => store._api.changeGardenCare(store._token, change),
          save: (edit) => store._api.saveGardenCare(store._token, edit),
          load: () => store._api.getGardenWorkspace(store._token, entryId),
        ),
      ),
    );
  }

  void _openStagingTab(NavigatorState navigator, int tab) {
    navigator.popUntil((route) => route.isFirst);
    if (tab == 0) return;
    if (tab == 1) {
      _openStagingGarden(navigator);
      return;
    }
    final store = _stagingStore;
    final s = AppLocalizations.of(context);
    if (tab == 2) {
      if (store == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(s.myGardenStagingSessionHelp)));
        return;
      }
      navigator.push<void>(
        MaterialPageRoute(
          builder: (_) => PrivateRemindersView(
            load: () => store._api.listReminders(store._token),
            onTabSelected: (tab) => _openStagingTab(navigator, tab),
            onOpen: (item, record) => _openStagingTracker(
              navigator,
              item.entry.id,
              recordTaskId: record ? item.task.id : null,
            ),
          ),
        ),
      );
      return;
    }
    navigator.push<void>(
      MaterialPageRoute(
        builder: (infoContext) => InfoScreen(
          onTabSelected: (tab) => _openStagingTab(navigator, tab),
          onSources: () => _openStagingTab(navigator, 0),
          onTutorial: () => unawaited(openDamPkaTutorials()),
          onSync: () => showDialog<void>(
            context: infoContext,
            builder: (c) => AlertDialog(
              title: Text(s.infoSync),
              content: Text(s.infoSyncHelp),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(c).pop(),
                  child: Text(s.back),
                ),
              ],
            ),
          ),
          onLanguage: () => showDialog<void>(
            context: infoContext,
            builder: (c) => SimpleDialog(
              title: Text(s.infoLanguage),
              children: [
                for (final (code, label) in [
                  ('en', 'English'),
                  ('km', 'ខ្មែរ'),
                ])
                  SimpleDialogOption(
                    onPressed: () {
                      LocalizedPreview.changeLanguage(context, Locale(code));
                      Navigator.of(c).pop();
                    },
                    child: Text(label),
                  ),
              ],
            ),
          ),
          onAccount: () => navigator.push<void>(
            MaterialPageRoute(
              builder: (_) => store == null
                  ? Scaffold(
                      appBar: AppBar(title: Text(s.accountPrivacyTitle)),
                      body: Center(child: Text(s.myGardenStagingSessionHelp)),
                    )
                  : PrivateAccountView(
                      verify: () async {
                        await store._api.checkSession(store._token);
                      },
                      logout: (all) =>
                          store._api.logout(store._token, allSessions: all),
                      onLibrary: () => _openStagingTab(navigator, 0),
                      onSignedOut: () {
                        setState(() {
                          _stagingStore = null;
                          _stagingGardenService = null;
                          _stagingGardenReader = null;
                        });
                        _openStagingTab(navigator, 0);
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }

  void _openStagingGardenSetup(
    BuildContext context,
    PlantDetailsPreviewData details,
    GardenSetupService service,
  ) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (routeContext) => GardenSetupFlow(
          details: details,
          service: service,
          staging: true,
          onSaved: (_) {
            final navigator = Navigator.of(routeContext);
            navigator.popUntil((route) => route.isFirst);
            _openStagingGarden(navigator);
          },
        ),
      ),
    );
  }

  Future<void> _openStagingDetails(BuildContext context, String plantId) {
    var load = _api.getPlantDetails(plantId);
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(
          builder: (context, setRouteState) =>
              FutureBuilder<PlantDetailsPreviewData?>(
                future: load,
                builder: (context, snapshot) {
                  final details = snapshot.data;
                  if (snapshot.connectionState == ConnectionState.done &&
                      details != null) {
                    final gardenService = _stagingGardenService;
                    return PlantDetailsScreen(
                      catalogueOnly: true,
                      data: details,
                      onPreviewAdd: gardenService == null
                          ? null
                          : () => _openStagingGardenSetup(
                              context,
                              details,
                              gardenService,
                            ),
                    );
                  }
                  final strings = AppLocalizations.of(context);
                  final loading =
                      snapshot.connectionState != ConnectionState.done;
                  return Scaffold(
                    appBar: AppBar(title: Text(strings.detailsCatalogue)),
                    body: Center(
                      child: loading
                          ? const CircularProgressIndicator()
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  snapshot.hasError
                                      ? strings.libraryErrorTitle
                                      : strings.libraryNoMatches,
                                ),
                                if (snapshot.hasError)
                                  TextButton(
                                    onPressed: () => setRouteState(
                                      () =>
                                          load = _api.getPlantDetails(plantId),
                                    ),
                                    child: Text(strings.libraryRetry),
                                  ),
                              ],
                            ),
                    ),
                  );
                },
              ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _careTracker.dispose();
    _myGardenService.dispose();
    _stagingGardenReader?.dispose();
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
      if (_useStaging)
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('STAGING · prototype catalogue and synthetic fixtures'),
        )
      else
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

const _useStaging = bool.fromEnvironment('LIBRARY_STAGING');

class _StagingGardenStore implements GardenSetupStore, MyGardenSource {
  const _StagingGardenStore(this._api, this._token);
  final SessionApi _api;
  final String _token;

  @override
  Future<List<MyGardenEntry>> load() async {
    try {
      final dashboard = await _api.getGardenDashboard(_token);
      final entries = dashboard.entries, reminders = dashboard.reminders;
      return [
        for (final entry in entries)
          MyGardenEntry.fromSummary(
            entry,
            reminders: [
              for (final reminder in reminders.where(
                (r) => r.entry.id == entry.id,
              ))
                GardenReminder(
                  kind: switch (reminder.task.recordKind) {
                    'check' => GardenReminderKind.check,
                    'fertilizer' => GardenReminderKind.fertilizer,
                    _ => GardenReminderKind.custom,
                  },
                  dueOn: reminder.dueOn,
                  title: reminder.task.description,
                ),
            ],
          ),
      ];
    } on SessionException catch (error) {
      throw MyGardenReadException(switch (error.statusCode) {
        401 => MyGardenReadFailure.sessionRequired,
        403 => MyGardenReadFailure.forbidden,
        _ => MyGardenReadFailure.unavailable,
      });
    }
  }

  @override
  Future<GardenSetupReceipt> save(GardenSetupOperation operation) async {
    try {
      return await _api.createGarden(_token, operation);
    } on SessionException catch (error) {
      throw GardenSetupException(
        error.statusCode == 401
            ? GardenSetupFailure.expired
            : GardenSetupFailure.notConfirmed,
      );
    }
  }
}
