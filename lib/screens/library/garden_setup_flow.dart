import 'package:flutter/material.dart';

import '../../data/models/garden_setup_draft.dart';
import '../../data/models/plant_details_preview_data.dart';
import '../../data/services/garden_setup_service.dart';
import '../../l10n/app_localizations.dart';
import 'library_widgets.dart';

String gardenStageLabel(AppLocalizations s, PlantGrowthStage? stage) =>
    switch (stage) {
      PlantGrowthStage.young => s.gardenStageYoung,
      PlantGrowthStage.active => s.gardenStageActive,
      PlantGrowthStage.flowerHarvest => s.gardenStageFlower,
      PlantGrowthStage.slowRest => s.gardenStageRest,
      null => s.gardenNotSelected,
    };

String conditionLabel(AppLocalizations s, GrowingCondition condition) =>
    switch (condition) {
      GrowingCondition.climate => s.gardenClimate,
      GrowingCondition.place => s.gardenPlace,
      GrowingCondition.sunlight => s.detailsSunlight,
      GrowingCondition.potSize => s.gardenPot,
      GrowingCondition.medium => s.gardenMedium,
      GrowingCondition.rain => s.gardenRain,
    };

String intervalLabel(AppLocalizations s, int? days) => days == null
    ? s.gardenReminderOff
    : '${s.gardenDays}: $days · ${s.gardenPersonalChoice}';

Widget gardenPanel(List<Widget> children, {bool tinted = false}) => Container(
  padding: const EdgeInsets.all(20),
  decoration: BoxDecoration(
    color: tinted ? const Color(0xFFE3F0E4) : Colors.white,
    border: Border.all(color: libraryBorder),
    borderRadius: BorderRadius.circular(16),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        children[i],
      ],
    ],
  ),
);

InputDecoration gardenInput(BuildContext context, String label) =>
    InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF2F6EF),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: libraryBorder),
      ),
      labelStyle: libraryText(context, 13, color: libraryMuted),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: libraryBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: libraryGreen),
      ),
    );

/// Figma's labelled pale-green choice field, with a full accessible tap target.
class GardenChoice extends StatelessWidget {
  const GardenChoice({
    super.key,
    required this.label,
    required this.value,
    required this.onPressed,
  });
  final String label;
  final String value;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: libraryText(context, 13, bold: true, color: libraryMuted),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          foregroundColor: libraryInk,
          backgroundColor: const Color(0xFFF2F6EF),
          side: const BorderSide(color: libraryBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: libraryText(context, 14),
        ),
        child: Text(value),
      ),
    ],
  );
}

enum _SavePhase { editing, saving, saved, failed, expired }

class GardenSetupFlow extends StatefulWidget {
  const GardenSetupFlow({
    super.key,
    required this.details,
    required this.service,
    required this.onSaved,
    this.staging = false,
  });
  final PlantDetailsPreviewData details;
  final GardenSetupService service;
  final ValueChanged<GardenSetupReceipt> onSaved;
  final bool staging;

  @override
  State<GardenSetupFlow> createState() => _GardenSetupFlowState();
}

class _GardenSetupFlowState extends State<GardenSetupFlow> {
  final _nickname = TextEditingController();
  final _form = GlobalKey<FormState>();
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  late PlantGrowthStage? _stage = widget.details.applicableStages.firstOrNull;
  Map<GrowingCondition, String> _conditions = {};
  int? _interval;
  int _step = 0;
  bool _ownPlan = false;
  _SavePhase _phase = _SavePhase.editing;
  GardenSetupOperation? _operation;
  GardenSetupReceipt? _receipt;
  bool _finished = false;

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onSaved(_receipt!);
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Widget _text(String value, {bool bold = false, double size = 14}) => Text(
    value,
    style: libraryText(
      context,
      size,
      bold: bold,
      color: bold ? libraryInk : libraryMuted,
    ),
  );

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() => _step--);
    }
  }

  Future<void> _chooseStage() async {
    final selected = await Navigator.of(context).push<PlantGrowthStage>(
      MaterialPageRoute(
        builder: (c) {
          final s = AppLocalizations.of(c);
          return LibraryFormPage(
            title: s.gardenStage,
            onBack: () => Navigator.of(c).pop(),
            children: [
              LibrarySelectionCard(
                label: s.gardenStage,
                value: gardenStageLabel(s, _stage),
              ),
              LibraryCard(
                title: s.gardenChooseStage,
                description: s.gardenStageHelp,
              ),
              for (final stage in widget.details.applicableStages)
                LibraryButton(
                  gardenStageLabel(s, stage),
                  selected: stage == _stage,
                  onPressed: () => Navigator.of(c).pop(stage),
                ),
            ],
          );
        },
      ),
    );
    if (mounted && selected != null) setState(() => _stage = selected);
  }

  Future<void> _chooseDate() async {
    // Picker range is a preview UI bound, not a claimed database constraint.
    final selected = await showDatePicker(
      context: context,
      useRootNavigator: false,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
    );
    if (mounted && selected != null) setState(() => _date = selected);
  }

  Future<void> _editConditions() async {
    final selected = await Navigator.of(context)
        .push<Map<GrowingCondition, String>>(
          MaterialPageRoute(
            builder: (_) => GardenConditionsEditor(
              initial: _conditions,
              staging: widget.staging,
            ),
          ),
        );
    if (mounted && selected != null) setState(() => _conditions = selected);
  }

  Future<void> _editInterval() async {
    final selected = await Navigator.of(context).push<({int? days})>(
      MaterialPageRoute(
        builder: (_) => GardenIntervalScreen(initial: _interval),
      ),
    );
    if (mounted && selected != null) setState(() => _interval = selected.days);
  }

  Future<void> _save() async {
    if (_phase == _SavePhase.saving || _phase == _SavePhase.saved) return;
    _operation ??= widget.service.prepare(
      GardenSetupDraft(
        details: widget.details,
        nickname: _nickname.text.trim(),
        startDate: _date,
        stage: _stage,
        conditions: _conditions,
        checkIntervalDays: _interval,
      ),
    );
    setState(() => _phase = _SavePhase.saving);
    try {
      final receipt = await widget.service.save(_operation!);
      if (!mounted) return;
      setState(() {
        _receipt = receipt;
        _phase = _SavePhase.saved;
      });
    } on GardenSetupException catch (e) {
      if (mounted) {
        setState(
          () => _phase = e.failure == GardenSetupFailure.expired
              ? _SavePhase.expired
              : _SavePhase.failed,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _phase = _SavePhase.failed);
    }
  }

  void _reviewPending() {
    final s = AppLocalizations.of(context);
    final draft = _operation!.draft;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (c) => LibraryFormPage(
          title: s.gardenReviewChange,
          onBack: () => Navigator.of(c).pop(),
          children: [
            LibraryCard(
              title: draft.nickname.isEmpty
                  ? draft.details.plant.displayName(s.localeName)
                  : draft.nickname,
              description:
                  '${draft.details.plant.scientificName}\n${MaterialLocalizations.of(c).formatMediumDate(draft.startDate)}\n${gardenStageLabel(s, draft.stage)}\n${intervalLabel(s, draft.checkIntervalDays)}',
            ),
            for (final entry in draft.conditions.entries)
              LibrarySelectionCard(
                label: conditionLabel(s, entry.key),
                value: entry.value,
              ),
            LibraryCard(
              title: s.gardenPendingTitle,
              description: s.gardenPendingHelp,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final plant = widget.details.plant;
    if (_phase != _SavePhase.editing) {
      final saving = _phase == _SavePhase.saving;
      final saved = _phase == _SavePhase.saved;
      final expired = _phase == _SavePhase.expired;
      return PopScope(
        canPop: false,
        child: LibraryFormPage(
          showBack: !saving && !saved,
          title: saving
              ? s.gardenSaving
              : saved
              ? s.gardenSaved
              : expired
              ? s.authExpiredTitle
              : s.gardenSaveFailed,
          // Preserve the submitted snapshot until its outcome is reconciled.
          onBack: saving
              ? () {}
              : saved
              ? _finish
              : _reviewPending,
          children: [
            LibraryCard(
              title: saving
                  ? s.gardenSavingTitle
                  : saved
                  ? s.gardenSavedTitle
                  : expired
                  ? s.authExpiredSubtitle
                  : s.gardenFailedTitle,
              description: saving
                  ? s.gardenSavingHelp
                  : saved
                  ? (widget.staging
                        ? s.gardenStagingSavedHelp
                        : s.gardenMockSavedHelp)
                  : expired
                  ? s.authExpiredExplanation
                  : s.gardenFailedHelp,
            ),
            if (saving) const LinearProgressIndicator(color: libraryGreen),
            if (saved)
              LibraryButton(
                s.gardenContinue,
                primary: true,
                onPressed: _finish,
              ),
            if (!saving && !saved) ...[
              LibraryButton(s.libraryRetry, primary: true, onPressed: _save),
              LibraryButton(s.gardenReviewChange, onPressed: _reviewPending),
            ],
          ],
        ),
      );
    }
    final title = switch (_step) {
      2 => s.gardenConditions,
      3 => s.gardenReminders,
      _ => s.detailsAdd,
    };
    final next = switch (_step) {
      0 => widget.staging ? s.gardenContinue : s.gardenContinuePlan,
      1 => s.gardenContinueConditions,
      2 => s.gardenReviewReminders,
      _ => s.gardenSavePlant,
    };
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: LibraryFormPage(
        key: ValueKey('garden-step-$_step'),
        title: title,
        onBack: _back,
        bottomAction: LibraryButton(
          next,
          primary: true,
          onPressed: () {
            FocusScope.of(context).unfocus();
            if (_step == 0 && !widget.staging && !_ownPlan) {
              _ownPlan = true;
            }
            if (_step == 1 && !_form.currentState!.validate()) return;
            if (_step == 3) {
              _save();
            } else {
              setState(() => _step++);
            }
          },
        ),
        children: [
          if (_step == 0) ...[
            _text(s.gardenPlanHelp),
            LibraryCard(
              title: plant.displayName(s.localeName),
              description:
                  '${plant.scientificName}\n${categoryLabel(s, plant.category)}',
            ),
            if (widget.staging)
              if (widget.details.careItems.isEmpty)
                LibraryCard(
                  title: s.gardenEmptyPlan,
                  description: s.gardenEmptyPlanHelp,
                )
              else
                gardenPanel([
                  _text(s.gardenStagingPlan, bold: true, size: 19),
                  for (final item in widget.details.careItems)
                    _text(item.description),
                  _text(s.gardenNoWaterSchedule),
                ], tinted: true)
            else ...[
              _text(s.gardenChoosePlan, bold: true, size: 19),
              _text(s.gardenReviewedOnly),
              Semantics(
                enabled: false,
                child: Opacity(
                  opacity: .55,
                  child: LibraryCard(
                    title: s.gardenTemplatePending,
                    description: s.gardenTemplatePendingHelp,
                  ),
                ),
              ),
              LibraryButton(
                s.gardenOwnPlan,
                selected: _ownPlan,
                onPressed: () => setState(() => _ownPlan = true),
              ),
              if (_ownPlan)
                gardenPanel([
                  _text(s.gardenEmptyPlan, bold: true),
                  _text(s.gardenEmptyPlanHelp),
                  _text(s.gardenNoWaterSchedule),
                ], tinted: true),
            ],
            _text(s.gardenNextSetup),
          ],
          if (_step == 1) ...[
            _text(s.gardenSetupHelp),
            Form(
              key: _form,
              child: gardenPanel([
                _text(plant.displayName(s.localeName), bold: true, size: 16),
                _text(s.gardenStepOne),
                TextFormField(
                  key: const ValueKey('garden-nickname'),
                  controller: _nickname,
                  style: libraryText(context, 14),
                  decoration: gardenInput(context, s.gardenNickname),
                  validator: (value) => (value ?? '').runes.length > 100
                      ? s.gardenNicknameError
                      : null,
                ),
                GardenChoice(
                  label: s.gardenStartDate,
                  value: MaterialLocalizations.of(context)
                      .formatShortDate(_date),
                  onPressed: _chooseDate,
                ),
                if (widget.details.applicableStages.isEmpty)
                  LibraryCard(
                    title: s.gardenStage,
                    description: s.gardenNoStageAvailable,
                  )
                else ...[
                  GardenChoice(
                    label: s.gardenStage,
                    value: gardenStageLabel(s, _stage),
                    onPressed: _chooseStage,
                  ),
                  _text(s.gardenStageHelp),
                  gardenPanel([
                    _text(s.gardenStageGuidance, bold: true),
                    _text(
                      widget.details.applicableStages
                          .map((stage) => gardenStageLabel(s, stage))
                          .join(' · '),
                    ),
                  ], tinted: true),
                ],
              ]),
            ),
            if (widget.details.applicableStages.isNotEmpty)
              LibraryCard(
                title: s.gardenBeginnerTip,
                description: s.gardenObserveStage,
              ),
          ],
          if (_step == 2) ...[
            _text(s.gardenConditionsHelp),
            gardenPanel([
              _text(s.gardenYourConditions, bold: true, size: 16),
              _text(s.gardenStepTwo),
              for (final condition in GrowingCondition.values)
                GardenChoice(
                  label: conditionLabel(s, condition),
                  value: _conditions[condition] ?? s.gardenNotSelected,
                  onPressed: _editConditions,
                ),
            ]),
            LibraryCard(
              title: s.gardenNotSure,
              description: s.gardenConditionsTip,
            ),
          ],
          if (_step == 3) ...[
            _text(s.gardenStepThree),
            gardenPanel([
              _text(s.gardenCheckReminder, bold: true, size: 16),
              _text(plant.displayName(s.localeName)),
              _text(s.gardenChooseInterval, bold: true, size: 23),
              _text(s.gardenReminderHelp),
              gardenPanel([
                _text(s.gardenHowCheck, bold: true),
                _text(s.gardenCheckPending),
              ], tinted: true),
            ]),
            gardenPanel([
              _text(s.gardenMakeWork, bold: true, size: 16),
              _text(s.gardenEditable),
              GardenChoice(
                label: s.gardenFrequency,
                value: intervalLabel(s, _interval),
                onPressed: _editInterval,
              ),
              _text(s.gardenCustomPrompt),
              LibraryButton(s.gardenCustomInterval, onPressed: _editInterval),
            ]),
            LibraryCard(
              title: s.gardenReminderStatus,
              description: s.gardenFertilizerOff,
            ),
          ],
        ],
      ),
    );
  }
}

class GardenConditionsEditor extends StatefulWidget {
  const GardenConditionsEditor({
    super.key,
    required this.initial,
    this.staging = false,
  });
  final Map<GrowingCondition, String> initial;
  final bool staging;
  @override
  State<GardenConditionsEditor> createState() => _GardenConditionsEditorState();
}

class _GardenConditionsEditorState extends State<GardenConditionsEditor> {
  final _form = GlobalKey<FormState>();
  late final _controllers = {
    for (final key in GrowingCondition.values)
      key: TextEditingController(text: widget.initial[key] ?? ''),
  };
  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return LibraryFormPage(
      title: s.gardenEditConditions,
      onBack: () => Navigator.of(context).pop(),
      bottomAction: LibraryButton(
        s.gardenSaveConditions,
        primary: true,
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          Navigator.of(context).pop({
            for (final entry in _controllers.entries)
              if (entry.value.text.trim().isNotEmpty)
                entry.key: entry.value.text.trim(),
          });
        },
      ),
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              for (final entry in _controllers.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: gardenPanel([
                    if (widget.staging && entry.key == GrowingCondition.place)
                      DropdownButtonFormField<String>(
                        initialValue: entry.value.text,
                        decoration: gardenInput(context, s.gardenPlace),
                        items: [
                          for (final (value, label) in [
                            ('', s.gardenNotSelected),
                            ('Indoor', s.gardenPlaceIndoor),
                            ('Balcony', s.gardenPlaceBalcony),
                            ('Outdoor', s.gardenPlaceOutdoor),
                          ])
                            DropdownMenuItem(value: value, child: Text(label)),
                        ],
                        onChanged: (value) => entry.value.text = value ?? '',
                      )
                    else
                      TextFormField(
                        key: ValueKey('condition-${entry.key.name}'),
                        controller: entry.value,
                        style: libraryText(context, 14),
                        decoration: gardenInput(
                          context,
                          conditionLabel(s, entry.key),
                        ),
                        validator: (value) => (value ?? '').runes.length > 200
                            ? s.gardenConditionError
                            : null,
                      ),
                  ]),
                ),
            ],
          ),
        ),
        LibraryCard(
          title: s.gardenIntervalUnchanged,
          description: s.gardenIntervalUnchangedHelp,
        ),
      ],
    );
  }
}

class GardenIntervalScreen extends StatefulWidget {
  const GardenIntervalScreen({super.key, this.initial});
  final int? initial;
  @override
  State<GardenIntervalScreen> createState() => _GardenIntervalScreenState();
}

class _GardenIntervalScreenState extends State<GardenIntervalScreen> {
  late int? _days = widget.initial;
  final _custom = TextEditingController();
  bool _customMode = false;
  bool _invalid = false;
  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return LibraryFormPage(
      title: s.gardenIntervalTitle,
      onBack: () => Navigator.of(context).pop(),
      bottomAction: LibraryButton(
        s.gardenUseInterval,
        primary: true,
        onPressed: () {
          final days = _customMode
              ? GardenSetupService.parseInterval(_custom.text)
              : _days;
          if (_customMode && days == null) {
            setState(() => _invalid = true);
            return;
          }
          Navigator.of(context).pop((days: days));
        },
      ),
      children: [
        LibrarySelectionCard(
          label: s.gardenSelectedInterval,
          value: _customMode ? _custom.text : intervalLabel(s, _days),
        ),
        LibraryCard(
          title: s.gardenPersonalSchedule,
          description: s.gardenScheduleDisclaimer,
        ),
        for (final days in [null, 1, 3, 7])
          LibraryButton(
            intervalLabel(s, days),
            selected: !_customMode && _days == days,
            onPressed: () => setState(() {
              _days = days;
              _customMode = false;
              _invalid = false;
            }),
          ),
        gardenPanel([
          TextField(
            key: const ValueKey('garden-custom-days'),
            controller: _custom,
            keyboardType: TextInputType.number,
            style: libraryText(context, 14),
            decoration: gardenInput(
              context,
              s.gardenCustomDays,
            ).copyWith(errorText: _invalid ? s.gardenIntervalError : null),
            onChanged: (_) => setState(() {
              _customMode = true;
              _invalid = false;
            }),
          ),
          _textHint(context, s.gardenPositiveDays),
        ]),
      ],
    );
  }

  Widget _textHint(BuildContext context, String text) =>
      Text(text, style: libraryText(context, 13, color: libraryMuted));
}
