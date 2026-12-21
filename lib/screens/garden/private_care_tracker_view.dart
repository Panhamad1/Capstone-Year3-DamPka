import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/garden_care_snapshot.dart';
import '../../data/models/garden_care_edit.dart';
import '../../data/models/garden_care_change.dart';
import '../../data/models/plant_details_preview_data.dart';
import '../../data/models/session_exception.dart';
import '../../l10n/app_localizations.dart';
import '../library/library_widgets.dart';
import 'care_tracker_widgets.dart';
import 'private_care_plan_editor.dart';
import 'private_care_action_editor.dart';

/// Saved copies only; an unavailable response never becomes an empty plan.
class PrivateCareTrackerView extends StatefulWidget {
  const PrivateCareTrackerView({
    super.key,
    required this.load,
    this.save,
    this.change,
    this.recordTaskId,
    this.onDeleted,
    this.onPhotos,
    this.onHistory,
    this.onPlantInfo,
  });
  final Future<GardenCareSnapshot> Function() load;
  final Future<void> Function(GardenCareEdit)? save;
  final Future<void> Function(GardenCareChange)? change;
  final String? recordTaskId;
  final VoidCallback? onDeleted;
  final Future<void> Function(GardenCareSnapshot)? onPhotos;
  final Future<void> Function(GardenCareSnapshot)? onHistory;
  final Future<void> Function(GardenCareSnapshot)? onPlantInfo;

  @override
  State<PrivateCareTrackerView> createState() => _PrivateCareTrackerViewState();
}

class _PrivateCareTrackerViewState extends State<PrivateCareTrackerView>
    with WidgetsBindingObserver {
  late Future<GardenCareSnapshot> _load;
  bool _editing = false;
  String? _action, _recordKind, _itemType;
  SavedCareItem? _task;
  late bool _initialRecord = widget.recordTaskId != null;
  void _reload() => setState(() {
    _editing = false;
    _action = null;
    _task = null;
    _recordKind = null;
    _initialRecord = false;
    _load = Future.sync(widget.load);
  });
  void _edit(
    String action, {
    SavedCareItem? task,
    String? recordKind,
    String? itemType,
  }) => setState(() {
    _action = action;
    _task = task;
    _recordKind = recordKind;
    _itemType = itemType;
  });
  SessionException? _accessError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load = Future.sync(widget.load);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Hide private data while away and reauthorize on return.
    setState(() {
      _editing = false;
      _action = null;
      _task = null;
      _recordKind = null;
      _initialRecord = false;
      _accessError = null;
      _load = state == AppLifecycleState.resumed
          ? Future.sync(widget.load)
          : Completer<GardenCareSnapshot>().future;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: libraryBackground,
      appBar: AppBar(title: Text(s.trackerFullPlan)),
      body: FutureBuilder<GardenCareSnapshot>(
        future: _load,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || _accessError != null) {
            final error = _accessError ?? snapshot.error;
            final status = error is SessionException ? error.statusCode : null;
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    status == 401
                        ? s.myGardenStagingSessionHelp
                        : s.trackerUnavailable,
                  ),
                  if (status != 401 && status != 403 && status != 404)
                    TextButton(
                      onPressed: () => setState(() {
                        _load = Future.sync(widget.load);
                      }),
                      child: Text(s.libraryRetry),
                    ),
                ],
              ),
            );
          }
          final data = snapshot.requireData;
          final checkTask=data.tasks.where((t)=>t.type==PlantCareItemType.careTask&&t.recordKind=='check').firstOrNull;
          final fertilizerTask=data.tasks.where((t)=>t.type==PlantCareItemType.careTask&&t.recordKind=='fertilizer').firstOrNull;
          SavedCareItem? initialTask;
          if (_initialRecord && data.entry.active == true) {
            for (final task in data.tasks) {
              if (task.id == widget.recordTaskId &&
                  task.type == PlantCareItemType.careTask) {
                initialTask = task;
              }
            }
          }
          if (_action != null || initialTask != null) {
            return PrivateCareActionEditor(
              base: data,
              kind: _action ?? 'record',
              itemType: _itemType,
              task: _task ?? initialTask,
              recordKind:
                  _recordKind ??
                  (initialTask == null
                      ? null
                      : switch (initialTask.recordKind) {
                          'check' => 'observation',
                          'fertilizer' => 'fertilized',
                          _ => 'taskDone',
                        }),
              save: widget.change!,
              onReload: _reload,
              onSaved: () {
                if (_action == 'delete') {
                  widget.onDeleted?.call();
                } else {
                  _reload();
                }
              },
              onCancel: () => setState(() {
                _action = null;
                _initialRecord = false;
              }),
              onAccessError: (e) => setState(() {
                _action = null;
                _initialRecord = false;
                _accessError = e;
              }),
            );
          }
          if (_editing) {
            return PrivateCarePlanEditor(
              base: data,
              save: widget.save!,
              onCancel: () => setState(() {
                _editing = false;
              }),
              onSaved: () => setState(() {
                _editing = false;
                _load = Future.sync(widget.load);
              }),
              onAccessError: (error) => setState(() {
                _editing = false;
                _accessError = error;
              }),
            );
          }
          String label(PlantCareItemType type) => switch (type) {
            PlantCareItemType.startStep => s.trackerGettingStarted,
            PlantCareItemType.careTask => s.trackerCareTasks,
            PlantCareItemType.milestone => s.trackerMilestones,
            PlantCareItemType.warningSign => s.trackerWarnings,
          };
          return SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TrackerPanel(
                        title: data.entry.displayName,
                        description: data.entry.scientificName??data.entry.plantId,
                        children: [
                          trackerText(
                            context,
                            '${s.gardenStartDate}: ${MaterialLocalizations.of(context).formatShortDate(data.entry.startDate!)}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if(widget.onPlantInfo!=null)TrackerAction(s.trackerPlantInfo,onPressed:()async{
                        await widget.onPlantInfo!(data);if(mounted)_reload();
                      }),
                      trackerText(
                        context,
                        widget.save == null
                            ? s.trackerStagingReadOnly
                            : s.trackerStagingSavedPlan,
                      ),
                      if (widget.save != null)
                        TrackerAction(
                          s.trackerEditPlan,
                          onPressed: () => setState(() {
                            _editing = true;
                          }),
                        ),
                      const SizedBox(height: 16),
                      if (widget.change != null) ...[
                        TrackerAction(
                          s.trackerAddStep,
                          onPressed: () =>
                              _edit('item.create', itemType: 'Start step'),
                        ),
                        TrackerAction(
                          s.trackerAddMilestone,
                          onPressed: () =>
                              _edit('item.create', itemType: 'Milestone'),
                        ),
                        if (widget.onPhotos != null)
                          TrackerAction(
                            s.trackerPhotos,
                            onPressed: () async {
                              await widget.onPhotos!(data);
                              if (mounted) _reload();
                            },
                          ),
                        TrackerAction(
                          s.trackerSettings,
                          onPressed: () => _edit('settings'),
                        ),
                        if (widget.onDeleted != null)
                          TrackerAction(
                            s.trackerDeleteEntry,
                            onPressed: () => _edit('delete'),
                          ),
                        TrackerAction(
                          s.trackerEditNote,
                          onPressed: () => _edit('note'),
                        ),
                        if (data.notes.isNotEmpty)
                          TrackerPanel(
                            title: s.trackerMyNotes,
                            description: data.notes,
                            children: const [],
                          ),
                        TrackerAction(
                          data.entry.active == true
                              ? s.trackerStopEntry
                              : s.trackerResumeEntry,
                          onPressed: () => _edit('status'),
                        ),
                        if (data.entry.active == true) ...[
                          TrackerAction(
                            s.trackerRecordCheck,
                            onPressed: () =>
                                _edit('record', recordKind: 'observation',task:checkTask),
                          ),
                          TrackerAction(
                            s.trackerRecordWater,
                            onPressed: () =>
                                _edit('record', recordKind: 'watered'),
                          ),
                          TrackerAction(
                            s.trackerRecordFertilizer,
                            onPressed: () =>
                                _edit('record', recordKind: 'fertilized',task:fertilizerTask),
                          ),
                        ],
                      ],
                      if (data.tasks.isEmpty)
                        TrackerPanel(
                          title: s.trackerEmptySavedPlan,
                          children: const [],
                        ),
                      for (final task in data.tasks) ...[
                        TrackerPanel(
                          title: label(task.type),
                          description: task.description,
                          children: [
                            if (!task.reminderEnabled)
                              trackerText(context, s.gardenReminderOff),
                            if (task.isDone)
                              trackerText(context, s.trackerTaskDone),
                            if (task.nextDue(data.entry) case final due?)
                              trackerText(
                                context,
                                '${s.trackerNextDue}: ${MaterialLocalizations.of(context).formatShortDate(due)}',
                              ),
                            if (widget.change != null &&
                                task.type == PlantCareItemType.careTask) ...[
                              TrackerAction(
                                s.trackerReminderPreferences,
                                onPressed: () =>
                                    _edit('task.schedule', task: task),
                              ),
                              if (data.entry.active == true)
                                TrackerAction(
                                  s.trackerRecordCare,
                                  onPressed: () => _edit(
                                    'record',
                                    task: task,
                                    recordKind: switch (task.recordKind) {
                                      'check' => 'observation',
                                      'fertilizer' => 'fertilized',
                                      _ => 'taskDone',
                                    },
                                  ),
                                ),
                            ],
                            if (widget.change != null &&
                                (task.type == PlantCareItemType.startStep ||
                                    task.type == PlantCareItemType.milestone))
                              TrackerAction(
                                s.trackerChecklistMilestone,
                                onPressed: () =>
                                    _edit('task.complete', task: task),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (widget.change != null)
                        TrackerPanel(
                          title: s.trackerHistory,
                          description: s.trackerRecentHistory,
                          children: [
                            if (widget.onHistory != null)
                              TrackerAction(
                                s.trackerViewAll,
                                onPressed: () async {
                                  await widget.onHistory!(data);
                                  if (mounted) _reload();
                                },
                              ),
                            if (data.records.isEmpty)
                              trackerText(context, s.trackerNoRecords),
                            for (final record in data.records.take(5))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    trackerText(context, switch (record.kind) {
                                      'observation' => s.trackerObserved,
                                      'watered' => s.trackerWatered,
                                      'fertilized' => s.trackerFertilized,
                                      _ => s.trackerTaskDone,
                                    }, bold: true),
                                    trackerText(
                                      context,
                                      MaterialLocalizations.of(context)
                                          .formatFullDate(
                                            record.occurredAt.toLocal(),
                                          ),
                                    ),
                                    if (record.moisture != null)
                                      trackerText(
                                        context,
                                        switch (record.moisture) {
                                          'dry' => s.trackerDry,
                                          'moist' => s.trackerMoist,
                                          _ => s.trackerWet,
                                        },
                                      ),
                                    if (record.taskDescription != null)
                                      trackerText(
                                        context,
                                        record.taskDescription!,
                                      ),
                                    if (record.note.isNotEmpty)
                                      trackerText(context, record.note),
                                  ],
                                ),
                              ),
                          ],
                        ),
                    ],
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
