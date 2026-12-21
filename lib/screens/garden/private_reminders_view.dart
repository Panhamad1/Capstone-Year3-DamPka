import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/my_garden_state.dart';
import '../../data/models/saved_garden_reminder.dart';
import '../../data/models/session_exception.dart';
import '../../l10n/app_localizations.dart';
import '../library/library_widgets.dart';
import 'care_tracker_widgets.dart';

/// Reminders are derived from confirmed personal intervals on open/refresh.
class PrivateRemindersView extends StatefulWidget {
  const PrivateRemindersView({
    super.key,
    required this.load,
    required this.onTabSelected,
    required this.onOpen,
    this.now,
  });
  final Future<List<SavedGardenReminder>> Function() load;
  final ValueChanged<int> onTabSelected;
  final Future<void> Function(SavedGardenReminder, bool record) onOpen;
  final DateTime Function()? now;
  @override
  State<PrivateRemindersView> createState() => _PrivateRemindersViewState();
}

class _PrivateRemindersViewState extends State<PrivateRemindersView>
    with WidgetsBindingObserver {
  late Future<List<SavedGardenReminder>> _load;
  late DateTime _today;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reload();
  }

  void _reload() {
    _today = widget.now?.call() ?? DateTime.now();
    _load = Future.sync(widget.load);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => setState(() {
    if (state == AppLifecycleState.resumed) {
      _reload();
    } else {
      _load = Completer<List<SavedGardenReminder>>().future;
    }
  });
  Future<void> _open(SavedGardenReminder item, bool record) async {
    await widget.onOpen(item, record);
    if (mounted) setState(_reload);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: libraryBackground,
      bottomNavigationBar: LibraryBottomNavigation(
        selectedIndex: 2,
        onSelected: widget.onTabSelected,
      ),
      body: FutureBuilder<List<SavedGardenReminder>>(
        future: _load,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final e = snapshot.error;
            final denied =
                e is SessionException && [401, 403, 404].contains(e.statusCode);
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    denied
                        ? s.myGardenStagingSessionHelp
                        : s.trackerRemindersUnavailable,
                  ),
                  if (!denied)
                    TextButton(
                      onPressed: () => setState(_reload),
                      child: Text(s.libraryRetry),
                    ),
                ],
              ),
            );
          }
          final items = [...snapshot.requireData]
            ..sort((a, b) => a.dueOn.compareTo(b.dueOn));
          final overdue = items
              .where((i) => i.due(_today) == GardenCheckDue.overdue)
              .toList();
          final today = items
              .where((i) => i.due(_today) == GardenCheckDue.today)
              .toList();
          final upcoming = items
              .where((i) => i.due(_today) == GardenCheckDue.upcoming)
              .toList();
          final attention = overdue.length + today.length;
          Widget task(SavedGardenReminder item) => TrackerPanel(
            title: item.entry.displayName,
            description: item.entry.scientificName??item.entry.plantId,
            children: [
              trackerText(
                context,
                item.task.description,
                bold: true,
                color: libraryInk,
              ),
              trackerText(
                context,
                '${s.trackerNextDue}: ${MaterialLocalizations.of(context).formatShortDate(item.dueOn)}',
              ),
              trackerText(context, s.trackerPersonalReminderLabel),
              const SizedBox(height: 12),
              TrackerAction(
                item.task.recordKind == 'check'
                    ? s.trackerRecordCheck
                    : s.trackerRecordCare,
                primary: true,
                onPressed: () => _open(item, true),
              ),
              const SizedBox(height: 8),
              TrackerAction(
                s.trackerFullPlan,
                onPressed: () => _open(item, false),
              ),
            ],
          );
          return RefreshIndicator(
            onRefresh: () async {
              setState(_reload);
              await _load;
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.libraryRemindersTab,
                          style: libraryText(
                            context,
                            29,
                            bold: true,
                            color: libraryInk,
                          ),
                        ),
                        const SizedBox(height: 8),
                        trackerText(
                          context,
                          s.trackerRemindersSubtitle,
                          size: 13,
                        ),
                        const SizedBox(height: 16),
                        if (attention == 0) ...[
                          Center(
                            child: Container(
                              width: 156,
                              height: 156,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE3F0E4),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Image.asset(
                                  'assets/capstone_ui/bell.png',
                                  width: 60,
                                  height: 60,
                                  excludeFromSemantics: true,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            s.trackerNoneDue,
                            textAlign: TextAlign.center,
                            style: libraryText(
                              context,
                              23,
                              bold: true,
                              color: libraryInk,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ] else ...[
                          TrackerPanel(
                            title: '$attention ${s.trackerTasksAttention}',
                            description: s.trackerRemindersHelp,
                            tinted: true,
                            children: [
                              trackerText(
                                context,
                                '${s.myGardenOverdue}: ${overdue.length} · ${s.myGardenDueToday}: ${today.length} · ${s.myGardenUpcoming}: ${upcoming.length}',
                                size: 13,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            s.myGardenOverdue,
                            style: libraryText(context, 19, bold: true),
                          ),
                          const SizedBox(height: 12),
                          if (overdue.isEmpty)
                            TrackerPanel(
                              description: s.trackerNoOverdue,
                              children: const [],
                            ),
                          for (final item in overdue) ...[
                            task(item),
                            const SizedBox(height: 16),
                          ],
                          Text(
                            s.myGardenDueToday,
                            style: libraryText(context, 19, bold: true),
                          ),
                          const SizedBox(height: 12),
                          for (final item in today) ...[
                            task(item),
                            const SizedBox(height: 16),
                          ],
                        ],
                        Text(
                          s.myGardenUpcoming,
                          style: libraryText(context, 19, bold: true),
                        ),
                        const SizedBox(height: 12),
                        if (upcoming.isEmpty)
                          trackerText(context, s.trackerNoUpcoming, size: 13),
                        for (final item in upcoming) ...[
                          task(item),
                          const SizedBox(height: 16),
                        ],
                        const SizedBox(height: 16),
                        TrackerPanel(
                          title: s.trackerRemindersFromPlan,
                          description: s.trackerCheckSafety,
                          children: const [],
                        ),
                        const SizedBox(height: 16),
                        TrackerAction(
                          s.libraryGardenTab,
                          primary: true,
                          onPressed: () => widget.onTabSelected(1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
