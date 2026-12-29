import 'package:flutter/material.dart';

import '../../data/models/care_tracker_data.dart';
import '../../data/models/my_garden_state.dart';
import '../../data/services/care_tracker_service.dart';
import '../../l10n/app_localizations.dart';
import '../library/garden_setup_flow.dart';
import '../library/library_widgets.dart';
import 'care_tracker_forms.dart';
import 'care_tracker_widgets.dart';

class CareTrackerHome extends StatefulWidget {
  const CareTrackerHome({
    super.key,
    required this.service,
    required this.entryId,
    required this.onBack,
    required this.onLibrary,
    required this.onPlantInfo,
  });
  final CareTrackerService service;
  final String entryId;
  final VoidCallback onBack, onLibrary;
  final ValueChanged<CareTrackerData> onPlantInfo;
  @override
  State<CareTrackerHome> createState() => _CareTrackerHomeState();
}

class _CareTrackerHomeState extends State<CareTrackerHome> {
  final _checklistKey = GlobalKey();
  late final _changes = widget.service.changes;
  CareTrackerService get service => widget.service;
  Future<T?> _push<T>(Widget page) =>
      Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));
  void _notice(String value) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
  Future<bool?> _record(CareRecordKind kind, {String? taskId}) => _push<bool>(
    TrackerRecordEditor(
      service: service,
      entryId: widget.entryId,
      kind: kind,
      taskId: taskId,
    ),
  );
  Future<void> _chooser() async {
    final s = AppLocalizations.of(context);
    await _push<void>(
      Builder(
        builder: (c) => LibraryFormPage(
          title: s.trackerRecordCare,
          onBack: () => Navigator.of(c).pop(),
          children: [
            for (final (label, kind) in [
              (s.trackerRecordCheck, CareRecordKind.observation),
              (s.trackerWatered, CareRecordKind.watered),
              (s.trackerFertilized, CareRecordKind.fertilized),
            ])
              TrackerAction(
                label,
                onPressed: () async {
                  final saved = await Navigator.of(c).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => TrackerRecordEditor(
                        service: service,
                        entryId: widget.entryId,
                        kind: kind,
                      ),
                    ),
                  );
                  if (c.mounted && saved == true) Navigator.of(c).pop();
                },
              ),
            TrackerAction(
              s.trackerChecklistMilestone,
              onPressed: () => Navigator.of(c).push<bool>(
                MaterialPageRoute(
                  builder: (_) => TrackerItemEditor(
                    service: service,
                    entryId: widget.entryId,
                    kind: CareItemKind.checklist,
                  ),
                ),
              ),
            ),
            TrackerAction(
              s.trackerPersonalNote,
              onPressed: () => Navigator.of(c).push<bool>(
                MaterialPageRoute(
                  builder: (_) => TrackerNoteEditor(
                    service: service,
                    entryId: widget.entryId,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _items(CareItemKind kind) async {
    final s = AppLocalizations.of(context);
    await _push<void>(
      StreamBuilder<void>(
        stream: service.changes,
        builder: (c, _) {
          final data = service.read(widget.entryId);
          return LibraryFormPage(
            title: kind == CareItemKind.checklist
                ? s.trackerChecklist
                : s.trackerMilestones,
            onBack: () => Navigator.of(c).pop(),
            children: [
              trackerIdentity(c, data),
              for (final item in data.itemsOf(kind))
                LibraryButton(
                  '${item.text}\n${item.completedOn == null ? s.trackerNotRecorded : MaterialLocalizations.of(c).formatShortDate(item.completedOn!)}',
                  onPressed: () => Navigator.of(c).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => TrackerItemEditor(
                        service: service,
                        entryId: data.id,
                        kind: kind,
                        item: item,
                      ),
                    ),
                  ),
                ),
              TrackerAction(
                kind == CareItemKind.checklist
                    ? s.trackerAddStep
                    : s.trackerAddMilestone,
                onPressed: () => Navigator.of(c).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => TrackerItemEditor(
                      service: service,
                      entryId: data.id,
                      kind: kind,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _history() async {
    final s = AppLocalizations.of(context);
    await _push<void>(
      StreamBuilder<void>(
        stream: service.changes,
        builder: (c, _) {
          final data = service.read(widget.entryId);
          return LibraryFormPage(
            title: s.trackerHistory,
            onBack: () => Navigator.of(c).pop(),
            children: [
              trackerIdentity(c, data),
              if (data.records.isEmpty)
                LibraryCard(
                  title: s.trackerNoRecords,
                  description: s.trackerHistoryHelp,
                ),
              for (final record in data.records) _recordCard(c, record),
              TrackerAction(
                s.trackerAddRecord,
                onPressed: () => Navigator.of(c).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => TrackerRecordEditor(
                      service: service,
                      entryId: data.id,
                      kind: CareRecordKind.observation,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _recordCard(BuildContext context, CareRecord record) {
    final s = AppLocalizations.of(context);
    return TrackerPanel(
      title: trackerRecordTitle(record, s),
      icon: record.kind == CareRecordKind.observation
          ? 'check_log'
          : record.kind == CareRecordKind.watered
          ? 'water_log'
          : record.kind == CareRecordKind.fertilized
          ? 'fertilizer'
          : 'done',
      iconSize: record.kind == CareRecordKind.fertilized
          ? 23
          : record.kind == CareRecordKind.taskDone
          ? 16
          : 20,
      description: trackerWhen(context, record.occurredAt),
      children: [
        if (record.moisture != null)
          trackerText(context, moistureLabel(record.moisture!, s)),
        if (record.note.isNotEmpty) trackerText(context, record.note),
      ],
    );
  }

  Future<void> _fertilizer() async {
    final data = service.read(widget.entryId);
    final value = await _push<({int? days})>(
      TrackerFertilizerEditor(initial: data.task('fertilizer')?.intervalDays),
    );
    if (!mounted || value == null) return;
    final change = service.saveTask(
      data.id,
      taskId: data.task('fertilizer')?.id,
      kind: CareTaskKind.fertilizer,
      intervalDays: value.days,
    );
    await saveTrackerChange(
      context,
      service,
      change,
      AppLocalizations.of(context).trackerFertilizerReminder,
    );
  }

  Future<void> _confirm(bool delete) async {
    final s = AppLocalizations.of(context);
    final data = service.read(widget.entryId);
    await _push<void>(
      Builder(
        builder: (c) => LibraryFormPage(
          title: delete ? s.trackerDeleteEntry : s.trackerStopEntry,
          onBack: () => Navigator.of(c).pop(),
          children: [
            trackerIdentity(c, data),
            LibraryCard(
              title: delete ? s.trackerDeleteEntry : s.trackerStopEntry,
              description: delete
                  ? s.trackerDeleteEntryHelp
                  : s.trackerStopHelp,
            ),
            TrackerAction(
              delete ? s.trackerConfirmDelete : s.trackerConfirmStop,
              primary: true,
              onPressed: () async {
                final saved = await saveTrackerChange(
                  c,
                  service,
                  delete ? service.delete(data.id) : service.stop(data.id),
                  trackerName(data, s),
                );
                if (!c.mounted || !saved) return;
                if (delete) {
                  widget.onBack();
                } else {
                  Navigator.of(c).pop();
                }
              },
            ),
            TrackerAction(s.cancel, onPressed: () => Navigator.of(c).pop()),
          ],
        ),
      ),
    );
  }

  Future<void> _manage() async {
    final s = AppLocalizations.of(context);
    await _push<void>(
      Builder(
        builder: (c) => LibraryFormPage(
          title: s.trackerManage,
          onBack: () => Navigator.of(c).pop(),
          children: [
            TrackerAction(
              s.trackerEditPlan,
              onPressed: () => Navigator.of(c).push<bool>(
                MaterialPageRoute(
                  builder: (_) => TrackerPlanEditor(
                    service: service,
                    entryId: widget.entryId,
                  ),
                ),
              ),
            ),
            TrackerAction(
              s.trackerSettings,
              onPressed: () => Navigator.of(c).push<bool>(
                MaterialPageRoute(
                  builder: (_) => TrackerSettingsEditor(
                    service: service,
                    entryId: widget.entryId,
                  ),
                ),
              ),
            ),
            TrackerAction(
              s.trackerPhotos,
              onPressed: () => _notice(s.trackerJournalPending),
            ),
            TrackerAction(s.trackerHistory, onPressed: _history),
            TrackerAction(s.trackerStopEntry, onPressed: () => _confirm(false)),
            TrackerAction(
              s.trackerDeleteEntry,
              onPressed: () => _confirm(true),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<void>(
    stream: _changes,
    builder: (context, _) {
      CareTrackerData data;
      try {
        data = service.read(widget.entryId);
      } on CareTrackerException {
        return LibraryFormPage(
          title: AppLocalizations.of(context).trackerUnavailable,
          onBack: widget.onBack,
          children: [
            TrackerAction(
              AppLocalizations.of(context).libraryGardenTab,
              onPressed: widget.onBack,
            ),
          ],
        );
      }
      final s = AppLocalizations.of(context);
      final checklist = data.itemsOf(CareItemKind.checklist);
      final completed = checklist.where((i) => i.completedOn != null).length;
      final check = data.task('check');
      final fertilizer = data.task('fertilizer');
      Widget heading(String text) => Semantics(
        header: true,
        child: trackerText(
          context,
          text,
          size: 20,
          bold: true,
          color: libraryInk,
        ),
      );
      String taskStatus(PersonalCareTask task) => switch (data.due(
        task,
        service.now,
      )) {
        GardenCheckDue.off =>
          data.entry.active ? s.gardenReminderOff : s.myGardenStopped,
        GardenCheckDue.overdue => s.myGardenOverdue,
        GardenCheckDue.today => s.myGardenDueToday,
        GardenCheckDue.upcoming =>
          '${task.kind == CareTaskKind.check ? s.myGardenNextCheck : s.trackerNextDue} · ${MaterialLocalizations.of(context).formatShortDate(data.nextDue(task)!)}',
      };
      final body = <Widget>[
        LibraryButton(s.libraryGardenTab, onPressed: widget.onBack),
        TrackerPanel(
          title: trackerName(data, s),
          description: data.draft.details.plant.displayName(s.localeName),
          children: [
            trackerText(
              context,
              '${s.gardenStartDate}: ${MaterialLocalizations.of(context).formatShortDate(data.draft.startDate)}',
              size: 13,
            ),
            if (!data.entry.active)
              trackerText(context, s.myGardenStopped, bold: true),
            TrackerAction(
              s.trackerPlantInfo,
              onPressed: () => widget.onPlantInfo(data),
            ),
          ],
        ),
        TrackerAction(s.trackerManage, onPressed: _manage),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFE3F0E4),
            borderRadius: BorderRadius.circular(12),
          ),
          child: trackerText(
            context,
            s.trackerPreview,
            size: 13,
            bold: true,
            color: libraryGreen,
          ),
        ),
        heading(s.trackerFullPlan),
        trackerText(context, s.trackerPlanHelp),
        TrackerPanel(
          title: s.trackerGettingStarted,
          icon: 'checklist',
          iconSize: 24,
          description: '${s.trackerProgress}: $completed/${checklist.length}',
          children: [
            trackerText(context, s.trackerOneTime),
            TrackerAction(
              s.trackerViewSteps,
              onPressed: () {
                final target = _checklistKey.currentContext;
                if (target != null) {
                  Scrollable.ensureVisible(
                    target,
                    duration: const Duration(milliseconds: 250),
                  );
                }
              },
            ),
            LinearProgressIndicator(
              value: checklist.isEmpty ? 0 : completed / checklist.length,
              color: libraryGreen,
              backgroundColor: const Color(0xFFE3F0E4),
              minHeight: 9,
              borderRadius: BorderRadius.circular(5),
            ),
          ],
        ),
        heading(s.trackerCareTasks),
        trackerText(context, s.trackerRecordActualCare),
        TrackerAction(
          s.trackerEditPlan,
          icon: 'edit',
          iconSize: 17,
          onPressed: () => _push<bool>(
            TrackerPlanEditor(service: service, entryId: data.id),
          ),
        ),
        TrackerAction(
          s.libraryRemindersTab,
          onPressed: () => _notice(s.myGardenRemindersPending),
        ),
        if (check != null)
          TrackerPanel(
            title: s.myGardenCheckTask,
            icon: 'water',
            iconSize: 23,
            description: taskStatus(check),
            children: [
              trackerText(context, s.trackerWaterSeparateHelp),
              Row(
                children: [
                  trackerIcon('clock', 15),
                  const SizedBox(width: 8),
                  Expanded(
                    child: trackerText(
                      context,
                      intervalLabel(s, check.intervalDays),
                      size: 13,
                    ),
                  ),
                ],
              ),
              TrackerAction(
                s.trackerRecordCheck,
                primary: true,
                icon: 'record',
                iconSize: 19,
                onPressed: () => _record(CareRecordKind.observation),
              ),
              if (data.lastDone(check) != null)
                trackerText(
                  context,
                  '${s.trackerLastObservation}: ${trackerWhen(context, data.lastDone(check)!)}',
                  size: 13,
                ),
            ],
          ),
        TrackerPanel(
          title: s.trackerFertilize,
          icon: 'fertilizer',
          iconSize: 23,
          description: fertilizer == null
              ? s.trackerNotSet
              : taskStatus(fertilizer),
          children: [
            trackerText(context, s.trackerFertilizerPending),
            TrackerAction(
              s.trackerSetInterval,
              icon: 'interval',
              iconSize: 16,
              onPressed: _fertilizer,
            ),
            TrackerAction(
              s.trackerFertilizerGuide,
              icon: 'done',
              iconSize: 16,
              onPressed: _fertilizer,
            ),
          ],
        ),
        for (final task in data.tasks.where(
          (t) => t.kind == CareTaskKind.custom,
        ))
          TrackerPanel(
            title: task.title,
            description: taskStatus(task),
            children: [
              trackerText(context, task.instructions),
              trackerText(context, intervalLabel(s, task.intervalDays)),
              TrackerAction(
                s.trackerRecordTask,
                onPressed: () =>
                    _record(CareRecordKind.taskDone, taskId: task.id),
              ),
            ],
          ),
        heading(s.trackerGettingStarted),
        TrackerPanel(
          key: _checklistKey,
          description: s.trackerChecklistHelp,
          children: [
            if (checklist.isEmpty) trackerText(context, s.trackerNoSteps),
            for (final item in checklist)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: trackerText(context, item.text, color: libraryInk),
                value: item.completedOn != null,
                activeColor: libraryGreen,
                onChanged: (_) => _push<bool>(
                  TrackerItemEditor(
                    service: service,
                    entryId: data.id,
                    kind: CareItemKind.checklist,
                    item: item,
                  ),
                ),
              ),
            TrackerAction(
              s.trackerAddStep,
              onPressed: () => _push<bool>(
                TrackerItemEditor(
                  service: service,
                  entryId: data.id,
                  kind: CareItemKind.checklist,
                ),
              ),
            ),
            TrackerAction(
              s.trackerEditSteps,
              onPressed: () => _items(CareItemKind.checklist),
            ),
          ],
        ),
        heading(s.trackerMilestones),
        trackerText(context, s.trackerMilestonesHelp),
        TrackerPanel(
          children: [
            if (data.itemsOf(CareItemKind.milestone).isEmpty)
              trackerText(context, s.trackerNoMilestones),
            for (final item in data.itemsOf(CareItemKind.milestone))
              LibraryButton(
                '${item.text}\n${item.completedOn == null ? s.trackerNotRecorded : MaterialLocalizations.of(context).formatShortDate(item.completedOn!)}',
                onPressed: () => _push<bool>(
                  TrackerItemEditor(
                    service: service,
                    entryId: data.id,
                    kind: CareItemKind.milestone,
                    item: item,
                  ),
                ),
              ),
            TrackerAction(
              s.trackerAddMilestone,
              onPressed: () => _push<bool>(
                TrackerItemEditor(
                  service: service,
                  entryId: data.id,
                  kind: CareItemKind.milestone,
                ),
              ),
            ),
          ],
        ),
        heading(s.trackerWarnings),
        TrackerPanel(
          icon: 'warning',
          iconSize: 21,
          title: s.trackerWarningsPending,
          children: [
            trackerText(context, s.trackerNoDiagnosis),
            const Divider(color: libraryBorder),
            Align(
              alignment: Alignment.centerLeft,
              child: trackerIcon('symptom', 21),
            ),
            trackerText(context, s.trackerResearchPending),
            TrackerAction(
              s.trackerProblems,
              onPressed: () => widget.onPlantInfo(data),
            ),
          ],
        ),
        heading(s.trackerCareLog),
        TrackerPanel(
          description: s.trackerHistoryHelp,
          children: [
            if (data.records.isEmpty) trackerText(context, s.trackerNoRecords),
            for (final record in data.records.take(2))
              _recordCard(context, record),
            TrackerAction(s.trackerAddRecord, onPressed: _history),
            TrackerAction(s.trackerViewAll, onPressed: _history),
          ],
        ),
        heading(s.trackerMyNotes),
        TrackerPanel(
          icon: 'note',
          iconSize: 21,
          title: s.trackerPersonalNote,
          description: data.note.isEmpty ? s.trackerNoNote : data.note,
          children: [
            TrackerAction(
              s.trackerEditNote,
              onPressed: () => _push<bool>(
                TrackerNoteEditor(service: service, entryId: data.id),
              ),
            ),
          ],
        ),
        heading(s.trackerManagePlant),
        TrackerPanel(
          children: [
            TrackerAction(s.trackerStopEntry, onPressed: () => _confirm(false)),
            trackerText(context, s.trackerStopHelp),
            const Divider(color: libraryBorder),
            TrackerAction(
              s.trackerDeleteEntry,
              onPressed: () => _confirm(true),
            ),
            trackerText(context, s.trackerDeleteEntryHelp),
          ],
        ),
        trackerText(context, s.trackerLocalOnly, size: 13),
      ];
      return Scaffold(
        backgroundColor: libraryBackground,
        body: SafeArea(
          child: SingleChildScrollView(
            key: PageStorageKey('tracker-${data.id}'),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < body.length; i++) ...[
                        if (i > 0) const SizedBox(height: 16),
                        body[i],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: TrackerAction(
                    s.trackerRecordCare,
                    primary: true,
                    icon: 'add',
                    iconSize: 22,
                    onPressed: _chooser,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
