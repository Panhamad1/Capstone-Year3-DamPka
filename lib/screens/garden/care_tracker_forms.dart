import 'package:flutter/material.dart';

import '../../data/models/care_tracker_data.dart';
import '../../data/models/garden_setup_draft.dart';
import '../../data/models/my_garden_state.dart';
import '../../data/services/care_tracker_service.dart';
import '../../l10n/app_localizations.dart';
import '../library/garden_setup_flow.dart';
import '../library/library_widgets.dart';
import 'care_tracker_widgets.dart';

String trackerWhen(BuildContext context, DateTime date) =>
    '${MaterialLocalizations.of(context).formatShortDate(date)} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(date))}';

Future<DateTime?> trackerPickDate(
  BuildContext context,
  CareTrackerService service,
  CareTrackerData data,
  DateTime initial, {
  bool time = false,
}) async {
  if (gardenDay(data.draft.startDate).isAfter(gardenDay(service.now))) {
    return null;
  }
  final date = await showDatePicker(
    context: context,
    useRootNavigator: false,
    initialDate: gardenDay(initial),
    firstDate: data.draft.startDate,
    lastDate: gardenDay(service.now),
  );
  if (date == null || !context.mounted) return null;
  if (!time) return date;
  final selected = await showTimePicker(
    context: context,
    useRootNavigator: false,
    initialTime: TimeOfDay.fromDateTime(initial),
  );
  return selected == null
      ? null
      : DateTime(
          date.year,
          date.month,
          date.day,
          selected.hour,
          selected.minute,
        );
}

/// Editors own local drafts. Back never writes; Save freezes a change for retry.
class TrackerRecordEditor extends StatefulWidget {
  const TrackerRecordEditor({
    super.key,
    required this.service,
    required this.entryId,
    required this.kind,
    this.taskId,
  });
  final CareTrackerService service;
  final String entryId;
  final CareRecordKind kind;
  final String? taskId;
  @override
  State<TrackerRecordEditor> createState() => _TrackerRecordEditorState();
}

class _TrackerRecordEditorState extends State<TrackerRecordEditor> {
  late final DateTime _opened = widget.service.now;
  late DateTime _date = _opened;
  final _note = TextEditingController();
  MoistureObservation? _moisture;
  String? _error;
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final data = widget.service.read(widget.entryId);
    final observation = widget.kind == CareRecordKind.observation;
    final title = observation
        ? (_moisture == null
              ? s.trackerRecordCheck
              : s.trackerReviewObservation)
        : widget.kind == CareRecordKind.watered
        ? s.trackerRecordWater
        : widget.kind == CareRecordKind.fertilized
        ? s.trackerRecordFertilizer
        : s.trackerRecordTask;
    return LibraryFormPage(
      title: title,
      onBack: () => Navigator.of(context).pop(),
      bottomAction: TrackerAction(
        observation && _moisture == null
            ? s.trackerSelectObservation
            : observation
            ? s.trackerSaveObservation
            : widget.kind == CareRecordKind.watered
            ? s.trackerConfirmWater
            : s.trackerSaveRecord,
        primary: true,
        onPressed: observation && _moisture == null
            ? null
            : () async {
                try {
                  final change = widget.service.record(
                    data.id,
                    widget.kind,
                    occurredAt: _date,
                    note: _note.text,
                    moisture: _moisture,
                    taskId: widget.taskId,
                  );
                  final saved = await saveTrackerChange(
                    context,
                    widget.service,
                    change,
                    '$title\n${trackerWhen(context, _date)}\n${_moisture == null ? '' : moistureLabel(_moisture!, s)}\n${_note.text}',
                  );
                  if (context.mounted && saved) Navigator.of(context).pop(true);
                } on ArgumentError {
                  setState(() => _error = s.trackerRecordError);
                }
              },
      ),
      children: [
        trackerIdentity(context, data),
        if (observation) ...[
          LibraryCard(
            title: _moisture == null
                ? s.trackerWhatObserved
                : s.trackerNotSaved,
            description: s.trackerObservationHelp,
          ),
          for (final value in MoistureObservation.values)
            LibraryButton(
              moistureLabel(value, s),
              selected: _moisture == value,
              onPressed: () => setState(() => _moisture = value),
            ),
          LibraryCard(
            title: s.trackerNeverByDate,
            description: s.trackerCheckSafety,
          ),
          LibraryCard(
            title: s.trackerWaterSeparate,
            description: s.trackerWaterSeparateHelp,
          ),
        ] else
          LibraryCard(
            title: widget.kind == CareRecordKind.watered
                ? s.trackerDidWater
                : widget.kind == CareRecordKind.fertilized
                ? s.trackerDidFertilize
                : s.trackerDidTask,
            description: widget.kind == CareRecordKind.watered
                ? s.trackerWaterConfirmHelp
                : widget.kind == CareRecordKind.fertilized
                ? s.trackerFertilizerRecordHelp
                : s.trackerTaskRecordHelp,
          ),
        GardenChoice(
          label: s.trackerDateTime,
          value: trackerWhen(context, _date),
          onPressed: () async {
            final value = await trackerPickDate(
              context,
              widget.service,
              data,
              _date,
              time: true,
            );
            if (mounted && value != null) setState(() => _date = value);
          },
        ),
        TextField(
          key: const ValueKey('care-record-note'),
          controller: _note,
          maxLines: 3,
          style: libraryText(context, 14),
          decoration: gardenInput(context, s.trackerOptionalNote),
        ),
        if (_error != null)
          Text(
            _error!,
            style: libraryText(context, 14, color: Colors.red.shade800),
          ),
      ],
    );
  }
}

class TrackerNoteEditor extends StatefulWidget {
  const TrackerNoteEditor({
    super.key,
    required this.service,
    required this.entryId,
  });
  final CareTrackerService service;
  final String entryId;
  @override
  State<TrackerNoteEditor> createState() => _TrackerNoteEditorState();
}

class _TrackerNoteEditorState extends State<TrackerNoteEditor> {
  late final _text = TextEditingController(
    text: widget.service.read(widget.entryId).note,
  );
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final data = widget.service.read(widget.entryId);
    return LibraryFormPage(
      title: s.trackerPersonalNote,
      onBack: () => Navigator.of(context).pop(),
      bottomAction: TrackerAction(
        s.trackerSaveNote,
        primary: true,
        onPressed: () async {
          if (!_form.currentState!.validate()) return;
          final saved = await saveTrackerChange(
            context,
            widget.service,
            widget.service.note(data.id, _text.text),
            _text.text,
          );
          if (context.mounted && saved) Navigator.of(context).pop(true);
        },
      ),
      children: [
        trackerIdentity(context, data),
        Form(
          key: _form,
          child: TextFormField(
            key: const ValueKey('care-note'),
            controller: _text,
            minLines: 5,
            maxLines: 12,
            style: libraryText(context, 14),
            decoration: gardenInput(context, s.trackerGardenNote),
            validator: (v) =>
                (v ?? '').runes.length > 4000 ? s.trackerNoteLimit : null,
          ),
        ),
      ],
    );
  }
}

class TrackerItemEditor extends StatefulWidget {
  const TrackerItemEditor({
    super.key,
    required this.service,
    required this.entryId,
    required this.kind,
    this.item,
  });
  final CareTrackerService service;
  final String entryId;
  final CareItemKind kind;
  final PersonalPlanItem? item;
  @override
  State<TrackerItemEditor> createState() => _TrackerItemEditorState();
}

class _TrackerItemEditorState extends State<TrackerItemEditor> {
  late CareItemKind _kind = widget.item?.kind ?? widget.kind;
  late DateTime? _completed = widget.item?.completedOn;
  late final _text = TextEditingController(text: widget.item?.text ?? '');
  final _form = GlobalKey<FormState>();
  String? _error;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final data = widget.service.read(widget.entryId);
    return LibraryFormPage(
      title: s.trackerChecklistMilestone,
      onBack: () => Navigator.of(context).pop(),
      bottomAction: TrackerAction(
        s.trackerSaveItem,
        primary: true,
        onPressed: () async {
          if (!_form.currentState!.validate()) return;
          try {
            final saved = await saveTrackerChange(
              context,
              widget.service,
              widget.service.saveItem(
                data.id,
                itemId: widget.item?.id,
                kind: _kind,
                text: _text.text,
                completedOn: _completed,
              ),
              _text.text,
            );
            if (context.mounted && saved) Navigator.of(context).pop(true);
          } on ArgumentError {
            setState(() => _error = s.trackerRecordError);
          }
        },
      ),
      children: [
        LibraryCard(
          title: s.trackerPersonalItem,
          description: s.trackerItemHelp,
        ),
        for (final kind in CareItemKind.values)
          LibraryButton(
            kind == CareItemKind.checklist
                ? s.trackerChecklist
                : s.trackerMilestone,
            selected: _kind == kind,
            onPressed: () => setState(() => _kind = kind),
          ),
        Form(
          key: _form,
          child: TextFormField(
            key: const ValueKey('care-item-text'),
            controller: _text,
            style: libraryText(context, 14),
            decoration: gardenInput(context, s.trackerItem),
            validator: (v) =>
                (v ?? '').trim().isEmpty || (v ?? '').runes.length > 300
                ? s.trackerItemError
                : null,
          ),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: trackerText(
            context,
            _kind == CareItemKind.checklist
                ? s.trackerCompleted
                : s.trackerReached,
          ),
          value: _completed != null,
          activeColor: libraryGreen,
          onChanged: (value) => setState(
            () => _completed = value == true
                ? gardenDay(widget.service.now)
                : null,
          ),
        ),
        GardenChoice(
          label: s.trackerDateObserved,
          value: _completed == null
              ? s.trackerNotRecorded
              : MaterialLocalizations.of(context).formatShortDate(_completed!),
          onPressed: () async {
            final value = await trackerPickDate(
              context,
              widget.service,
              data,
              _completed ?? widget.service.now,
            );
            if (mounted && value != null) setState(() => _completed = value);
          },
        ),
        if (_error != null)
          Text(
            _error!,
            style: libraryText(context, 14, color: Colors.red.shade800),
          ),
      ],
    );
  }
}

class TrackerTaskEditor extends StatefulWidget {
  const TrackerTaskEditor({
    super.key,
    required this.service,
    required this.entryId,
    this.task,
  });
  final CareTrackerService service;
  final String entryId;
  final PersonalCareTask? task;
  @override
  State<TrackerTaskEditor> createState() => _TrackerTaskEditorState();
}

class _TrackerTaskEditorState extends State<TrackerTaskEditor> {
  late final _title = TextEditingController(text: widget.task?.title ?? '');
  late final _instructions = TextEditingController(
    text: widget.task?.instructions ?? '',
  );
  late int? _days = widget.task?.intervalDays;
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _title.dispose();
    _instructions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final kind = widget.task?.kind ?? CareTaskKind.custom;
    return LibraryFormPage(
      title: widget.task == null ? s.trackerAddTask : s.trackerEditTask,
      onBack: () => Navigator.of(context).pop(),
      bottomAction: TrackerAction(
        s.trackerSaveTask,
        primary: true,
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          Navigator.of(context).pop(
            PersonalCareTask(
              id: widget.task?.id ?? widget.service.newLocalId('task'),
              kind: kind,
              title: _title.text.trim(),
              instructions: _instructions.text.trim(),
              intervalDays: _days,
            ),
          );
        },
      ),
      children: [
        LibraryCard(
          title: s.trackerGuideIntervalUnavailable,
          description: s.trackerPersonalIntervalHelp,
        ),
        Form(
          key: _form,
          child: Column(
            children: [
              if (kind == CareTaskKind.custom)
                TextFormField(
                  key: const ValueKey('care-task-name'),
                  controller: _title,
                  style: libraryText(context, 14),
                  decoration: gardenInput(context, s.trackerTaskName),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty || (v ?? '').runes.length > 100
                      ? s.trackerTaskNameError
                      : null,
                ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('care-task-instructions'),
                controller: _instructions,
                maxLines: 3,
                style: libraryText(context, 14),
                decoration: gardenInput(context, s.trackerInstructions),
                validator: (v) =>
                    (v ?? '').runes.length > 2000 ? s.trackerRecordError : null,
              ),
            ],
          ),
        ),
        GardenChoice(
          label: s.gardenFrequency,
          value: intervalLabel(s, _days),
          onPressed: () async {
            final value = await Navigator.of(context).push<({int? days})>(
              MaterialPageRoute(
                builder: (_) => GardenIntervalScreen(initial: _days),
              ),
            );
            if (mounted && value != null) setState(() => _days = value.days);
          },
        ),
        LibraryButton(
          s.trackerNoReminder,
          onPressed: () => setState(() => _days = null),
        ),
      ],
    );
  }
}

class TrackerPlanEditor extends StatefulWidget {
  const TrackerPlanEditor({
    super.key,
    required this.service,
    required this.entryId,
  });
  final CareTrackerService service;
  final String entryId;
  @override
  State<TrackerPlanEditor> createState() => _TrackerPlanEditorState();
}

class _TrackerPlanEditorState extends State<TrackerPlanEditor> {
  late final _base = widget.service.read(widget.entryId);
  late final _tasks = [..._base.tasks];
  String? _error;
  Future<void> _edit(PersonalCareTask? task) async {
    final value = await Navigator.of(context).push<PersonalCareTask>(
      MaterialPageRoute(
        builder: (_) => TrackerTaskEditor(
          service: widget.service,
          entryId: widget.entryId,
          task: task,
        ),
      ),
    );
    if (mounted && value != null) {
      setState(() {
        _tasks.removeWhere((t) => t.id == value.id);
        _tasks.add(value);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return LibraryFormPage(
      title: s.trackerEditPlan,
      onBack: () => Navigator.of(context).pop(),
      bottomAction: TrackerAction(
        s.trackerSavePlan,
        primary: true,
        onPressed: () async {
          try {
            final saved = await saveTrackerChange(
              context,
              widget.service,
              widget.service.plan(
                widget.entryId,
                _tasks,
                expectedRevision: _base.revision,
              ),
              s.trackerPersonalPlan,
            );
            if (context.mounted && saved) Navigator.of(context).pop(true);
          } on ArgumentError {
            setState(() => _error = s.trackerRecordError);
          }
        },
      ),
      children: [
        trackerIdentity(context, _base),
        LibraryCard(
          title: s.trackerPersonalPlan,
          description: s.trackerOnlyThisEntry,
        ),
        TrackerAction(
          s.trackerRestoreGuide,
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (c) => LibraryFormPage(
                title: s.gardenTemplatePending,
                onBack: () => Navigator.of(c).pop(),
                children: [
                  LibraryCard(
                    title: s.trackerRestorePending,
                    description: s.trackerRestoreHelp,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_tasks.isEmpty)
          LibraryCard(
            title: s.trackerNoTasks,
            description: s.trackerEmptyPlanHelp,
          ),
        for (final task in _tasks)
          TrackerPanel(
            title: trackerTaskTitle(task, s),
            description: intervalLabel(s, task.intervalDays),
            children: [
              trackerText(
                context,
                task.instructions.isEmpty
                    ? s.trackerPersonalIntervalHelp
                    : task.instructions,
              ),
              TrackerAction(s.trackerEditTask, onPressed: () => _edit(task)),
              TrackerAction(
                s.trackerRemoveTask,
                onPressed: () async {
                  final confirmed = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (c) => LibraryFormPage(
                        title: s.trackerDeleteTask,
                        onBack: () => Navigator.of(c).pop(),
                        children: [
                          LibraryCard(
                            title: s.trackerDeleteTask,
                            description: s.trackerDeleteTaskHelp,
                          ),
                          TrackerAction(
                            s.trackerConfirmDelete,
                            onPressed: () => Navigator.of(c).pop(true),
                          ),
                          TrackerAction(
                            s.cancel,
                            onPressed: () => Navigator.of(c).pop(false),
                          ),
                        ],
                      ),
                    ),
                  );
                  if (mounted && confirmed == true) {
                    setState(() => _tasks.removeWhere((t) => t.id == task.id));
                  }
                },
              ),
            ],
          ),
        TrackerAction(s.trackerAddTask, onPressed: () => _edit(null)),
        if (_error != null)
          Text(
            _error!,
            style: libraryText(context, 14, color: Colors.red.shade800),
          ),
      ],
    );
  }
}

class TrackerFertilizerEditor extends StatefulWidget {
  const TrackerFertilizerEditor({super.key, required this.initial});
  final int? initial;
  @override
  State<TrackerFertilizerEditor> createState() =>
      _TrackerFertilizerEditorState();
}

class _TrackerFertilizerEditorState extends State<TrackerFertilizerEditor> {
  late int? _days = widget.initial;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return LibraryFormPage(
      title: s.trackerFertilizerGuide,
      onBack: () => Navigator.of(context).pop(),
      bottomAction: TrackerAction(
        s.trackerUsePersonalReminder,
        primary: true,
        onPressed: () => Navigator.of(context).pop((days: _days)),
      ),
      children: [
        LibraryCard(
          title: s.detailsPending,
          description: s.trackerFertilizerPending,
        ),
        LibraryCard(
          title: s.trackerGuideIntervalUnavailable,
          description: s.trackerFertilizerSafety,
        ),
        GardenChoice(
          label: s.trackerFertilizerReminder,
          value: intervalLabel(s, _days),
          onPressed: () async {
            final value = await Navigator.of(context).push<({int? days})>(
              MaterialPageRoute(
                builder: (_) => GardenIntervalScreen(initial: _days),
              ),
            );
            if (mounted && value != null) setState(() => _days = value.days);
          },
        ),
        TrackerAction(
          s.trackerKeepOff,
          onPressed: () => setState(() => _days = null),
        ),
      ],
    );
  }
}

class TrackerSettingsEditor extends StatefulWidget {
  const TrackerSettingsEditor({
    super.key,
    required this.service,
    required this.entryId,
  });
  final CareTrackerService service;
  final String entryId;
  @override
  State<TrackerSettingsEditor> createState() => _TrackerSettingsEditorState();
}

class _TrackerSettingsEditorState extends State<TrackerSettingsEditor> {
  late final _base = widget.service.read(widget.entryId);
  late var _stage = _base.draft.stage;
  late var _conditions = {..._base.draft.conditions};
  late int? _check = _base.draft.checkIntervalDays;
  late int? _fertilizer = _base.task('fertilizer')?.intervalDays;
  String? _error;
  Future<void> _editConditions() async {
    final value = await Navigator.of(context)
        .push<Map<GrowingCondition, String>>(
          MaterialPageRoute(
            builder: (_) => GardenConditionsEditor(initial: _conditions),
          ),
        );
    if (mounted && value != null) setState(() => _conditions = value);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return LibraryFormPage(
      title: s.trackerSettings,
      onBack: () => Navigator.of(context).pop(),
      bottomAction: TrackerAction(
        s.trackerSaveSettings,
        primary: true,
        onPressed: () async {
          try {
            final saved = await saveTrackerChange(
              context,
              widget.service,
              widget.service.settings(
                widget.entryId,
                stage: _stage,
                conditions: _conditions,
                checkDays: _check,
                fertilizerDays: _fertilizer,
              ),
              s.trackerSettings,
            );
            if (context.mounted && saved) Navigator.of(context).pop(true);
          } on ArgumentError {
            setState(() => _error = s.trackerRecordError);
          }
        },
      ),
      children: [
        trackerIdentity(context, _base),
        TrackerPanel(
          title: s.gardenConditions,
          description: s.gardenIntervalUnchangedHelp,
          children: [
            for (final condition in GrowingCondition.values)
              GardenChoice(
                label: conditionLabel(s, condition),
                value: _conditions[condition] ?? s.gardenNotSelected,
                onPressed: _editConditions,
              ),
            GardenChoice(
              label: s.gardenStage,
              value: gardenStageLabel(s, _stage),
              onPressed: () async {
                final value = await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (c) => LibraryFormPage(
                      title: s.gardenStage,
                      onBack: () => Navigator.of(c).pop(),
                      children: [
                        for (final stage
                            in _base.draft.details.applicableStages)
                          LibraryButton(
                            gardenStageLabel(s, stage),
                            selected: stage == _stage,
                            onPressed: () => Navigator.of(c).pop(stage),
                          ),
                      ],
                    ),
                  ),
                );
                if (mounted && value != null) setState(() => _stage = value);
              },
            ),
          ],
        ),
        TrackerPanel(
          title: s.trackerReminderPreferences,
          description: s.trackerNoRecalculate,
          children: [
            GardenChoice(
              label: s.myGardenCheckTask,
              value: intervalLabel(s, _check),
              onPressed: () async {
                final value = await Navigator.of(context).push<({int? days})>(
                  MaterialPageRoute(
                    builder: (_) => GardenIntervalScreen(initial: _check),
                  ),
                );
                if (mounted && value != null) {
                  setState(() => _check = value.days);
                }
              },
            ),
            GardenChoice(
              label: s.trackerFertilizerReminder,
              value: intervalLabel(s, _fertilizer),
              onPressed: () async {
                final value = await Navigator.of(context).push<({int? days})>(
                  MaterialPageRoute(
                    builder: (_) =>
                        TrackerFertilizerEditor(initial: _fertilizer),
                  ),
                );
                if (mounted && value != null) {
                  setState(() => _fertilizer = value.days);
                }
              },
            ),
          ],
        ),
        if (_error != null)
          Text(
            _error!,
            style: libraryText(context, 14, color: Colors.red.shade800),
          ),
      ],
    );
  }
}
