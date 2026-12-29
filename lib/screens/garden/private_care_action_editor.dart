import 'package:flutter/material.dart';

import '../../data/models/garden_care_change.dart';
import '../../data/models/garden_care_snapshot.dart';
import '../../data/models/session_exception.dart';
import '../../data/models/garden_setup_draft.dart';
import '../../l10n/app_localizations.dart';
import '../library/garden_setup_flow.dart';
import '../library/library_widgets.dart';
import 'care_tracker_widgets.dart';

/// Shares the approved tracker form layout. The parent removes this entire
/// draft on lifecycle lock; retries keep the original operation and timestamp.
class PrivateCareActionEditor extends StatefulWidget {
  const PrivateCareActionEditor({
    super.key,
    required this.base,
    required this.kind,
    required this.save,
    required this.onSaved,
    required this.onReload,
    required this.onCancel,
    required this.onAccessError,
    this.task,
    this.recordKind,
    this.itemType,
  });
  final GardenCareSnapshot base;
  final String kind;
  final SavedCareItem? task;
  final String? recordKind;
  final String? itemType;
  final Future<void> Function(GardenCareChange) save;
  final VoidCallback onSaved, onCancel, onReload;
  final ValueChanged<SessionException> onAccessError;
  @override
  State<PrivateCareActionEditor> createState() =>
      _PrivateCareActionEditorState();
}

class _PrivateCareActionEditorState extends State<PrivateCareActionEditor> {
  final _form = GlobalKey<FormState>();
  late String _itemType = widget.itemType ?? 'Start step';
  late final DateTime _opened = DateTime.now();
  late final _recordDate = TextEditingController(
    text: _opened.toIso8601String().split('T').first,
  );
  late final _recordTime = TextEditingController(
    text:
        '${_opened.hour.toString().padLeft(2, '0')}:${_opened.minute.toString().padLeft(2, '0')}',
  );
  late final _nickname = TextEditingController(
    text: widget.base.entry.nickname ?? '',
  );
  late final _start = TextEditingController(
    text: widget.base.entry.startDate!.toIso8601String().split('T').first,
  );
  late String _stage = widget.base.settings['stage_id'] ?? '';
  late String _place = widget.base.settings['growing_place'] ?? '';
  late final _conditions = {
    for (final key in [
      'climate_option',
      'sunlight_option',
      'pot_size',
      'potting_mix',
      'rain_exposure',
    ])
      key: TextEditingController(text: widget.base.settings[key] ?? ''),
  };
  late final _text = TextEditingController(
    text: widget.kind == 'note' ? widget.base.notes : '',
  );
  late final _days = TextEditingController(
    text: widget.task?.intervalDays?.toString() ?? '',
  );
  late String _category = widget.task?.recordKind ?? 'custom';
  late bool _enabled = widget.task?.reminderEnabled ?? false;
  late bool _done = widget.task?.isDone ?? false;
  String? _moisture;
  GardenCareChange? _operation;
  bool _saving = false, _conflict = false;
  String? _error;
  @override
  void dispose() {
    _text.dispose();
    _days.dispose();
    _recordDate.dispose();
    _recordTime.dispose();
    _nickname.dispose();
    _start.dispose();
    for (final controller in _conditions.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _conflict || !_form.currentState!.validate()) return;
    if (widget.kind == 'record' &&
        widget.recordKind == 'observation' &&
        _moisture == null) {
      return;
    }
    DateTime? occurredAt;
    if (widget.kind == 'record') {
      occurredAt = DateTime.tryParse(
        '${_recordDate.text.trim()}T${_recordTime.text.trim()}',
      );
      if (occurredAt == null ||
          occurredAt.isAfter(DateTime.now()) ||
          occurredAt.isBefore(widget.base.entry.startDate!)) {
        setState(
          () => _error = AppLocalizations.of(context).trackerRecordError,
        );
        return;
      }
    }
    _operation ??= GardenCareChange(
      widget.base,
      widget.kind,
      switch (widget.kind) {
        'item.create' => {
          'item_type': _itemType,
          'description': _text.text.trim(),
        },
        'delete' => {},
        'settings' => {
          'nickname': _nickname.text,
          'start_date': _start.text.trim(),
          'stage_id': _stage.isEmpty ? null : _stage,
          'conditions': {
            for (final entry in _conditions.entries)
              if (entry.value.text.trim().isNotEmpty)
                entry.key: entry.value.text.trim(),
            if (_place.isNotEmpty) 'growing_place': _place,
          },
        },
        'note' => {'text': _text.text},
        'status' => {'active': widget.base.entry.active != true},
        'task.complete' => {'task_id': widget.task!.id, 'done': _done},
        'task.schedule' => {
          'task_id': widget.task!.id,
          'record_kind': _category,
          'enabled': _enabled,
          'interval_days': _days.text.trim().isEmpty
              ? null
              : int.parse(_days.text.trim()),
        },
        _ => {
          'task_id': widget.task?.id,
          'kind': widget.recordKind,
          'moisture': _moisture,
          'note': _text.text,
          'occurred_at': occurredAt!.toUtc().toIso8601String(),
        },
      },
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.save(_operation!);
      if (mounted) widget.onSaved();
    } on SessionException catch (e) {
      if (!mounted) return;
      if ([401, 403, 404].contains(e.statusCode)) {
        widget.onAccessError(e);
        return;
      }
      setState(() {
        _saving = false;
        _conflict = e.statusCode == 409;
        _error = _conflict
            ? AppLocalizations.of(context).trackerConflictHelp
            : AppLocalizations.of(context).trackerPrivateSaveUnconfirmed;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = AppLocalizations.of(context).trackerPrivateSaveUnconfirmed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final editable = _operation == null;
    final record = widget.kind == 'record';
    final observation = widget.recordKind == 'observation';
    final title = switch (widget.kind) {
      'note' => s.trackerEditNote,
      'item.create' => s.trackerPersonalItem,
      'settings' => s.trackerSettings,
      'delete' => s.trackerDeleteEntry,
      'status' =>
        widget.base.entry.active == true
            ? s.trackerStopEntry
            : s.trackerResumeEntry,
      'task.schedule' => s.trackerReminderPreferences,
      'task.complete' => s.trackerChecklistMilestone,
      _ => switch (widget.recordKind) {
        'observation' => s.trackerRecordCheck,
        'watered' => s.trackerRecordWater,
        'fertilized' => s.trackerRecordFertilizer,
        _ => s.trackerRecordTask,
      },
    };
    return PopScope(
      canPop: !_saving,
      child: LibraryFormPage(
        title: title,
        onBack: () {
          if (!_saving) widget.onCancel();
        },
        bottomAction: _saving
            ? const Center(child: CircularProgressIndicator())
            : TrackerAction(
                _conflict
                    ? s.trackerReloadPlan
                    : _operation != null
                    ? s.libraryRetry
                    : widget.kind == 'delete'
                    ? s.trackerConfirmDelete
                    : widget.kind == 'settings'
                    ? s.trackerSaveSettings
                    : widget.kind == 'note'
                    ? s.trackerSaveNote
                    : widget.kind == 'item.create'
                    ? s.trackerSaveItem
                    : widget.kind == 'status'
                    ? (widget.base.entry.active == true
                          ? s.trackerConfirmStop
                          : s.trackerResumeEntry)
                    : record
                    ? (widget.recordKind == 'watered'
                          ? s.trackerConfirmWater
                          : s.trackerSaveRecord)
                    : s.trackerSavePlan,
                primary: true,
                onPressed: _conflict ? widget.onReload : _save,
              ),
        children: [
          LibraryCard(
            title: widget.base.entry.displayName,
            description: widget.task?.description ?? s.trackerOnlyThisEntry,
          ),
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.kind == 'item.create') ...[
                  DropdownButtonFormField<String>(
                    initialValue: _itemType,
                    decoration: gardenInput(context, s.trackerItem),
                    items: [
                      for (final (key, label) in [
                        ('Start step', s.trackerChecklist),
                        ('Care task', s.trackerCareTasks),
                        ('Milestone', s.trackerMilestone),
                        ('Warning sign', s.trackerWarnings),
                      ])
                        DropdownMenuItem(value: key, child: Text(label)),
                    ],
                    onChanged: editable
                        ? (v) => setState(() => _itemType = v!)
                        : null,
                  ),
                  TextFormField(
                    controller: _text,
                    enabled: editable,
                    minLines: 2,
                    maxLines: 5,
                    decoration: gardenInput(context, s.trackerItem),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ||
                            (v ?? '').runes.length > 2000
                        ? s.trackerPrivateTextError
                        : null,
                  ),
                ],
                if (widget.kind == 'delete')
                  LibraryCard(
                    title: s.trackerDeleteEntry,
                    description: s.trackerPrivateDeleteHelp,
                  ),
                if (widget.kind == 'settings') ...[
                  LibraryCard(
                    title: s.trackerNoRecalculate,
                    description: s.trackerSettingsDateHelp,
                  ),
                  TextFormField(
                    controller: _nickname,
                    enabled: editable,
                    decoration: gardenInput(context, s.gardenEntryName),
                    validator: (v) => (v ?? '').runes.length > 100
                        ? s.trackerTaskNameError
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _start,
                    enabled: editable,
                    decoration: gardenInput(
                      context,
                      '${s.gardenStartDate} · YYYY-MM-DD',
                    ),
                    validator: (v) {
                      final date = DateTime.tryParse(v?.trim() ?? '');
                      return date == null ||
                              !RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$')
                                  .hasMatch(v!.trim()) ||
                              v.startsWith('0000-') ||
                              date.toIso8601String().split('T').first !=
                                  v.trim()
                          ? s.trackerRecordError
                          : null;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _stage,
                    decoration: gardenInput(context, s.gardenStage),
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(s.gardenNotSelected),
                      ),
                      for (final stage in widget.base.applicableStages)
                        DropdownMenuItem(
                          value: stage.id,
                          child: Text(gardenStageLabel(s, stage)),
                        ),
                    ],
                    onChanged: editable
                        ? (v) => setState(() => _stage = v!)
                        : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _place,
                    decoration: gardenInput(context, s.gardenPlace),
                    items: [
                      for (final (key, label) in [
                        ('', s.gardenNotSelected),
                        ('Indoor', s.gardenPlaceIndoor),
                        ('Balcony', s.gardenPlaceBalcony),
                        ('Outdoor', s.gardenPlaceOutdoor),
                      ])
                        DropdownMenuItem(value: key, child: Text(label)),
                    ],
                    onChanged: editable
                        ? (v) => setState(() => _place = v!)
                        : null,
                  ),
                  for (final (key, condition) in [
                    ('climate_option', GrowingCondition.climate),
                    ('sunlight_option', GrowingCondition.sunlight),
                    ('pot_size', GrowingCondition.potSize),
                    ('potting_mix', GrowingCondition.medium),
                    ('rain_exposure', GrowingCondition.rain),
                  ]) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _conditions[key],
                      enabled: editable,
                      decoration: gardenInput(
                        context,
                        conditionLabel(s, condition),
                      ),
                      validator: (v) => (v ?? '').runes.length > 200
                          ? s.trackerPrivateTextError
                          : null,
                    ),
                  ],
                ],
                if (widget.kind == 'status')
                  LibraryCard(
                    title: title,
                    description: widget.base.entry.active == true
                        ? s.trackerStopHelp
                        : s.trackerResumeHelp,
                  ),
                if (widget.kind == 'task.complete')
                  CheckboxListTile(
                    value: _done,
                    title: Text(s.trackerCompleted),
                    onChanged: editable
                        ? (v) => setState(() => _done = v!)
                        : null,
                  ),
                if (widget.kind == 'task.schedule') ...[
                  LibraryCard(
                    title: s.trackerPersonalIntervalHelp,
                    description: s.trackerNoRecalculate,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: gardenInput(context, s.trackerCareRecordType),
                    items: [
                      for (final (key, label) in [
                        ('check', s.myGardenCheckTask),
                        ('fertilizer', s.trackerFertilize),
                        ('custom', s.trackerRecordTask),
                      ])
                        DropdownMenuItem(value: key, child: Text(label)),
                    ],
                    onChanged: editable
                        ? (v) => setState(() => _category = v!)
                        : null,
                  ),
                  if (_category == 'fertilizer')
                    LibraryCard(
                      title: s.trackerFertilizerGuide,
                      description: s.trackerFertilizerSafety,
                    ),
                  SwitchListTile(
                    value: _enabled,
                    title: Text(s.trackerUsePersonalReminder),
                    onChanged: editable
                        ? (v) => setState(() => _enabled = v)
                        : null,
                  ),
                  TextFormField(
                    controller: _days,
                    enabled: editable,
                    keyboardType: TextInputType.number,
                    decoration: gardenInput(context, s.gardenIntervalTitle),
                    validator: (v) {
                      final days = int.tryParse(v?.trim() ?? '');
                      return !_enabled && (v ?? '').trim().isEmpty
                          ? null
                          : days == null || days < 1 || days > 3650
                          ? s.trackerIntervalLimit
                          : null;
                    },
                  ),
                ],
                if (record) ...[
                  LibraryCard(
                    title: observation
                        ? s.trackerWhatObserved
                        : widget.recordKind == 'watered'
                        ? s.trackerDidWater
                        : widget.recordKind == 'fertilized'
                        ? s.trackerDidFertilize
                        : s.trackerDidTask,
                    description: observation
                        ? s.trackerObservationHelp
                        : widget.recordKind == 'watered'
                        ? s.trackerWaterConfirmHelp
                        : widget.recordKind == 'fertilized'
                        ? s.trackerFertilizerRecordHelp
                        : s.trackerTaskRecordHelp,
                  ),
                  if (observation) ...[
                    for (final (key, label) in [
                      ('dry', s.trackerDry),
                      ('moist', s.trackerMoist),
                      ('wet', s.trackerWet),
                    ])
                      if (editable)
                        LibraryButton(
                          label,
                          selected: _moisture == key,
                          onPressed: () => setState(() => _moisture = key),
                        )
                      else if (_moisture == key)
                        Text(label),
                    if (_moisture == null) Text(s.trackerSelectObservation),
                    LibraryCard(
                      title: s.trackerWaterSeparate,
                      description: s.trackerWaterSeparateHelp,
                    ),
                  ],
                  Text(s.trackerRecordDateHelp),
                  TextFormField(
                    controller: _recordDate,
                    enabled: editable,
                    decoration: gardenInput(context, s.trackerRecordDate),
                    validator: (v) {
                      final date = DateTime.tryParse(v?.trim() ?? '');
                      return date == null ||
                              !RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$')
                                  .hasMatch(v!.trim()) ||
                              date.toIso8601String().split('T').first !=
                                  v.trim()
                          ? s.trackerRecordError
                          : null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _recordTime,
                    enabled: editable,
                    decoration: gardenInput(context, s.trackerRecordTime),
                    validator: (v) =>
                        RegExp(r'^([01][0-9]|2[0-3]):[0-5][0-9]$')
                            .hasMatch(v?.trim() ?? '')
                        ? null
                        : s.trackerRecordError,
                  ),
                ],
                if (widget.kind == 'note' || record)
                  TextFormField(
                    controller: _text,
                    enabled: editable,
                    minLines: 3,
                    maxLines: 6,
                    decoration: gardenInput(
                      context,
                      record ? s.trackerOptionalNote : s.trackerPersonalNote,
                    ),
                    validator: (v) =>
                        (v ?? '').runes.length > (record ? 2000 : 4000)
                        ? s.trackerPrivateTextError
                        : null,
                  ),
                if (_error != null)
                  Text(
                    _error!,
                    style: libraryText(context, 14, color: Colors.red.shade800),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
