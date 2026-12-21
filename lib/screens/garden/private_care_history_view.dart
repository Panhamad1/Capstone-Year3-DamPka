import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/garden_care_snapshot.dart';
import '../../data/models/session_exception.dart';
import '../../l10n/app_localizations.dart';
import '../library/library_widgets.dart';
import 'care_tracker_widgets.dart';

class PrivateCareHistoryView extends StatefulWidget {
  const PrivateCareHistoryView({
    super.key,
    required this.name,
    required this.load,
  });
  final String name;
  final Future<GardenHistoryPage> Function(int offset) load;
  @override
  State<PrivateCareHistoryView> createState() => _PrivateCareHistoryViewState();
}

class _PrivateCareHistoryViewState extends State<PrivateCareHistoryView>
    with WidgetsBindingObserver {
  late Future<GardenHistoryPage> _load;
  int _offset = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load = Future.sync(() => widget.load(0));
  }

  void _reload(int offset) => setState(() {
    _offset = offset;
    _load = Future.sync(() => widget.load(offset));
  });
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => setState(() {
    _offset = 0;
    _load = state == AppLifecycleState.resumed
        ? Future.sync(() => widget.load(0))
        : Completer<GardenHistoryPage>().future;
  });
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: libraryBackground,
      appBar: AppBar(title: Text(s.trackerHistory)),
      body: FutureBuilder<GardenHistoryPage>(
        future: _load,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final e = snapshot.error,
                denied =
                    e is SessionException &&
                    [401, 403, 404].contains(e.statusCode);
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    denied
                        ? s.myGardenStagingSessionHelp
                        : s.trackerUnavailable,
                  ),
                  if (!denied)
                    TrackerAction(
                      s.libraryRetry,
                      onPressed: () => _reload(_offset),
                    ),
                ],
              ),
            );
          }
          final page = snapshot.requireData;
          return RefreshIndicator(
            onRefresh: () async {
              _reload(0);
              await _load;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                TrackerPanel(
                  title: widget.name,
                  description: s.trackerHistoryHelp,
                  children: const [],
                ),
                const SizedBox(height: 16),
                if (page.records.isEmpty) Text(s.trackerNoRecords),
                for (final record in page.records) ...[
                  TrackerPanel(
                    title: switch (record.kind) {
                      'observation' => s.trackerObserved,
                      'watered' => s.trackerWatered,
                      'fertilized' => s.trackerFertilized,
                      _ => s.trackerTaskDone,
                    },
                    description:
                        '${MaterialLocalizations.of(context).formatFullDate(record.occurredAt.toLocal())} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(record.occurredAt.toLocal()))}',
                    children: [
                      if (record.moisture != null)
                        trackerText(context, switch (record.moisture) {
                          'dry' => s.trackerDry,
                          'moist' => s.trackerMoist,
                          _ => s.trackerWet,
                        }),
                      if (record.taskDescription != null)
                        trackerText(context, record.taskDescription!),
                      if (record.note.isNotEmpty)
                        trackerText(context, record.note),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                if (_offset > 0)
                  TrackerAction(
                    s.previousPage,
                    onPressed: () => _reload(_offset >= 20 ? _offset - 20 : 0),
                  ),
                if (page.nextOffset != null)
                  TrackerAction(
                    s.nextPage,
                    onPressed: () => _reload(page.nextOffset!),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
