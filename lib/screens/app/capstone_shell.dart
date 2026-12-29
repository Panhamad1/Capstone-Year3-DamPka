import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/plant_library_state.dart';
import '../../data/services/plant_library_service.dart';
import '../../data/services/session_service.dart';
import '../../data/services/session_garden_source.dart';
import '../../data/services/garden_setup_service.dart';
import '../../data/services/my_garden_service.dart';
import '../../l10n/app_localizations.dart';
import '../../platform/plant_library_api.dart';
import '../../platform/garden_photo_picker.dart';
import '../../platform/tutorial_link.dart';
import '../auth/session_destination_screen.dart';
import '../garden/my_garden_view.dart';
import '../garden/private_care_tracker_view.dart';
import '../garden/private_care_history_view.dart';
import '../garden/private_reminders_view.dart';
import '../garden/private_photo_journal_view.dart';
import '../info/info_screen.dart';
import '../library/garden_setup_flow.dart';
import '../library/library_results_screen.dart';
import '../library/library_search_screen.dart';
import '../library/library_filters_screen.dart';
import '../library/library_status_screen.dart';
import '../library/library_widgets.dart';
import '../library/plant_details_screen.dart';

/// The real four-tab app. Private callbacks stay inside SessionService's guard.
class CapstoneShell extends StatefulWidget {
  const CapstoneShell({
    super.key,
    required this.catalogue,
    required this.session,
    required this.privateEnabled,
    required this.onSignIn,
    required this.onLogout,
    required this.onLanguage,
    this.initialPlantId,
    this.onInitialPlantOpened,
    this.pickPhoto = pickGardenPhoto,
  });
  final PlantLibraryApi catalogue;
  final SessionService session;
  final bool privateEnabled;
  final ValueChanged<String?> onSignIn;
  final ValueChanged<bool> onLogout;
  final ValueChanged<Locale> onLanguage;
  final String? initialPlantId;
  final VoidCallback? onInitialPlantOpened;
  final Future<PickedGardenPhoto?> Function() pickPhoto;
  @override
  State<CapstoneShell> createState() => _CapstoneShellState();
}

class _CapstoneShellState extends State<CapstoneShell> {
  final _navigator = GlobalKey<NavigatorState>();
  late final _library = PlantLibraryService(api: widget.catalogue);
  late final _updates = _library.changes;
  late final _source = SessionGardenSource(widget.session);
  late final _garden = MyGardenService(source: _source);
  late final _setup = GardenSetupService(_source);
  @override
  void initState() {
    super.initState();
    unawaited(_library.search());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.initialPlantId != null) {
        final id = widget.initialPlantId!;
        widget.onInitialPlantOpened?.call();
        unawaited(_details(id));
      }
    });
  }

  @override
  void dispose() {
    _library.dispose();
    _garden.dispose();
    super.dispose();
  }

  void _request(PlantLibrarySearch s) => unawaited(
    _library.search(
      query: s.query,
      category: s.category,
      difficulty: s.difficulty,
      limit: s.limit,
    ),
  );
  void _back() {
    final nav = _navigator.currentState!;
    if (nav.canPop()) {
      nav.pop();
    } else if (!widget.privateEnabled) {
      widget.onSignIn(null);
    } else {
      _tab(3);
    }
  }

  void _search() {
    final nav = _navigator.currentState!;
    nav.push<void>(
      MaterialPageRoute(
        builder: (_) => LibrarySearchScreen(
          initialQuery: _library.state.search.query,
          onBack: nav.pop,
          onSearch: (query) {
            final s = _library.state.search;
            _request(
              PlantLibrarySearch(
                query: query,
                category: s.category,
                difficulty: s.difficulty,
              ),
            );
            nav.push<void>(
              MaterialPageRoute(
                builder: (_) => _results(LibraryResultsMode.search),
              ),
            );
          },
          onFilters: (query) => _filters(query),
        ),
      ),
    );
  }

  void _filters([String? query]) {
    final nav = _navigator.currentState!, s = _library.state.search;
    nav.push<void>(
      MaterialPageRoute(
        builder: (_) => LibraryFiltersScreen(
          initialSearch: PlantLibrarySearch(
            query: query ?? s.query,
            category: s.category,
            difficulty: s.difficulty,
          ),
          onBack: nav.pop,
          onApply: (selection) {
            _request(selection);
            nav.pop();
            nav.push<void>(
              MaterialPageRoute(
                builder: (_) => _results(LibraryResultsMode.filtered),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _results(LibraryResultsMode mode) => StreamBuilder<PlantLibraryState>(
    stream: _updates,
    initialData: _library.state,
    builder: (context, snapshot) {
      final state = snapshot.data ?? _library.state;
      if (state.status == PlantLibraryStatus.results ||
          state.status == PlantLibraryStatus.noMatches) {
        return LibraryResultsScreen(
          state: state,
          mode: mode,
          onBack: _back,
          onSearch: _search,
          onFilters: _filters,
          onClearSearch: () {
            final s = state.search;
            _request(
              PlantLibrarySearch(
                category: s.category,
                difficulty: s.difficulty,
              ),
            );
          },
          onClearFilters: () =>
              _request(PlantLibrarySearch(query: state.search.query)),
          onPlantSelected: (plant) => unawaited(_details(plant.plantId)),
          onTabSelected: _tab,
          onRetry: () => unawaited(_library.retry()),
        );
      }
      return Scaffold(
        body: LibraryStatusScreen(
          state: switch (state.status) {
            PlantLibraryStatus.emptyCatalogue => LibraryMessageState.empty,
            PlantLibraryStatus.error => LibraryMessageState.error,
            _ => LibraryMessageState.loading,
          },
          onBack: _back,
          onRefresh: () => unawaited(_library.refresh()),
          onRetry: () => unawaited(_library.retry()),
        ),
        bottomNavigationBar: LibraryBottomNavigation(
          selectedIndex: 0,
          onSelected: _tab,
        ),
      );
    },
  );
  Future<void> _details(String id) {
    var load = _library.details(id);
    final nav = _navigator.currentState!;
    return nav.push<void>(
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(
          builder: (context, setRoute) => FutureBuilder(
            future: load,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              final data = snapshot.data?.data;
              if (snapshot.hasError || data == null) {
                return Scaffold(
                  appBar: AppBar(
                    title: Text(AppLocalizations.of(context).detailsCatalogue),
                  ),
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(AppLocalizations.of(context).libraryErrorTitle),
                        if (snapshot.hasError)
                          TextButton(
                            onPressed: () =>
                                setRoute(() => load = _library.details(id)),
                            child: Text(
                              AppLocalizations.of(context).libraryRetry,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }
              return PlantDetailsScreen(
                data: data,
                catalogueOnly: true,
                onReconnect: snapshot.data!.cached
                    ? () => setRoute(() => load = _library.details(id))
                    : null,
                onPreviewAdd: () {
                  if (!widget.privateEnabled) {
                    widget.onSignIn(id);
                    return;
                  }
                  nav.push<void>(
                    MaterialPageRoute(
                      builder: (_) => GardenSetupFlow(
                        details: data,
                        service: _setup,
                        staging: true,
                        onSaved: (_) => _tab(1),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _tracker(String entry, {String? record}) {
    final nav = _navigator.currentState!, session = widget.session;
    return nav.push<void>(
      MaterialPageRoute(
        builder: (_) => PrivateCareTrackerView(
          load: () => session.gardenWorkspace(entry),
          save: session.saveGardenPlan,
          change: session.changeGarden,
          recordTaskId: record,
          onDeleted: nav.pop,
          onPlantInfo: (data) => _details(data.entry.plantId),
          onHistory: (data) => nav.push<void>(
            MaterialPageRoute(
              builder: (_) => PrivateCareHistoryView(
                name: data.entry.displayName,
                load: (offset) => session.gardenHistory(entry, offset),
              ),
            ),
          ),
          onPhotos: (data) => nav.push<void>(
            MaterialPageRoute(
              builder: (_) => PrivatePhotoJournalView(
                entryId: entry,
                name: data.entry.displayName,
                load: (offset) => session.gardenPhotos(entry, offset),
                image: (photo) => session.gardenPhoto(entry, photo),
                upload: session.uploadGardenPhoto,
                remove: (photo, operation) =>
                    session.deleteGardenPhoto(entry, photo, operation),
                pick: widget.pickPhoto,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _tab(int tab) {
    final nav = _navigator.currentState!;
    nav.popUntil((r) => r.isFirst);
    if (tab == 0) return;
    if ((tab == 1 || tab == 2) && !widget.privateEnabled) {
      widget.onSignIn(null);
      return;
    }
    if (tab == 1) {
      nav.push<void>(
        MaterialPageRoute(
          builder: (_) => MyGardenView(
            service: _garden,
            summaryOnly: true,
            savedReminders: true,
            onLibrary: () => _tab(0),
            onReminders: () => _tab(2),
            onInfo: () => _tab(3),
            onSignIn: () => widget.onSignIn(null),
            onEntrySelected: (entry) async {
              await _tracker(entry.id);
              if (mounted) unawaited(_garden.load());
            },
          ),
        ),
      );
      return;
    }
    if (tab == 2) {
      nav.push<void>(
        MaterialPageRoute(
          builder: (_) => PrivateRemindersView(
            load: widget.session.reminders,
            onTabSelected: _tab,
            onOpen: (item, record) =>
                _tracker(item.entry.id, record: record ? item.task.id : null),
          ),
        ),
      );
      return;
    }
    nav.push<void>(
      MaterialPageRoute(
        builder: (infoContext) => InfoScreen(
          onTabSelected: _tab,
          onSources: () => _tab(0),
          onTutorial: () async {
            final opened = await openDamPkaTutorials();
            if (!opened && infoContext.mounted) {
              ScaffoldMessenger.of(infoContext).showSnackBar(
                SnackBar(
                  content: Text(
                    AppLocalizations.of(infoContext).infoTutorialOpenFailed,
                  ),
                ),
              );
            }
          },
          onSync: () => showDialog<void>(
            context: infoContext,
            useRootNavigator: false,
            builder: (c) => AlertDialog(
              title: Text(AppLocalizations.of(c).infoSync),
              content: Text(AppLocalizations.of(c).infoSyncHelp),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(c).pop(),
                  child: Text(AppLocalizations.of(c).back),
                ),
              ],
            ),
          ),
          onLanguage: () => showDialog<void>(
            context: infoContext,
            useRootNavigator: false,
            builder: (c) => SimpleDialog(
              title: Text(AppLocalizations.of(c).infoLanguage),
              children: [
                for (final (code, label) in [
                  ('en', 'English'),
                  ('km', 'ខ្មែរ'),
                ])
                  SimpleDialogOption(
                    onPressed: () {
                      Navigator.of(c).pop();
                      widget.onLanguage(Locale(code));
                    },
                    child: Text(label),
                  ),
              ],
            ),
          ),
          onAccount: () {
            if (!widget.privateEnabled) {
              widget.onSignIn(null);
              return;
            }
            nav.push<void>(
              MaterialPageRoute(
                builder: (_) => SessionDestinationScreen(
                  verified: true,
                  onAction: () => _tab(0),
                  onSignOut: () => widget.onLogout(false),
                  onSignOutAll: () => widget.onLogout(true),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Navigator(
    key: _navigator,
    onGenerateRoute: (_) =>
        MaterialPageRoute(builder: (_) => _results(LibraryResultsMode.library)),
  );
}
