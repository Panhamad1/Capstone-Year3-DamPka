import 'package:flutter/material.dart';

import '../../data/models/care_tracker_data.dart';
import '../../data/services/care_tracker_service.dart';
import '../../l10n/app_localizations.dart';
import '../library/library_widgets.dart';

String trackerName(CareTrackerData data, AppLocalizations s) =>
    data.draft.nickname.trim().isEmpty
    ? data.draft.details.plant.displayName(s.localeName)
    : data.draft.nickname;
String trackerTaskTitle(PersonalCareTask task, AppLocalizations s) =>
    switch (task.kind) {
      CareTaskKind.check => s.myGardenCheckTask,
      CareTaskKind.fertilizer => s.trackerFertilize,
      CareTaskKind.custom => task.title,
    };
String trackerRecordTitle(CareRecord record, AppLocalizations s) =>
    switch (record.kind) {
      CareRecordKind.observation => s.trackerObserved,
      CareRecordKind.watered => s.trackerWatered,
      CareRecordKind.fertilized => s.trackerFertilized,
      CareRecordKind.taskDone => s.trackerTaskDone,
    };
String moistureLabel(MoistureObservation value, AppLocalizations s) =>
    switch (value) {
      MoistureObservation.dry => s.trackerDry,
      MoistureObservation.moist => s.trackerMoist,
      MoistureObservation.wet => s.trackerWet,
    };

Widget trackerText(
  BuildContext context,
  String value, {
  double size = 14,
  bool bold = false,
  Color color = libraryMuted,
}) => Text(
  value,
  style: libraryText(context, size, bold: bold, color: color),
);
Widget trackerIcon(String name, double size) => Image.asset(
  'assets/tracker_ui/$name.png',
  width: size,
  height: size,
  excludeFromSemantics: true,
);

class TrackerPanel extends StatelessWidget {
  const TrackerPanel({
    super.key,
    this.title,
    this.description,
    this.icon,
    this.iconSize = 21,
    required this.children,
    this.tinted = false,
  });
  final String? title, description, icon;
  final double iconSize;
  final List<Widget> children;
  final bool tinted;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: tinted ? const Color(0xFFE3F0E4) : Colors.white,
      border: Border.all(color: libraryBorder),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (icon != null)
            Align(
              alignment: Alignment.centerLeft,
              child: icon == 'note'
                  ? Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE3F0E4),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: trackerIcon(icon!, iconSize),
                    )
                  : trackerIcon(icon!, iconSize),
            ),
          if (title != null) ...[
            if (icon != null) const SizedBox(height: 12),
            trackerText(
              context,
              title!,
              size: 18,
              bold: true,
              color: libraryInk,
            ),
          ],
          if (description != null) ...[
            const SizedBox(height: 8),
            trackerText(context, description!, size: 13),
          ],
          for (final child in children) ...[const SizedBox(height: 12), child],
        ],
      ),
    ),
  );
}

class TrackerAction extends StatelessWidget {
  const TrackerAction(
    this.label, {
    super.key,
    required this.onPressed,
    this.primary = false,
    this.icon,
    this.iconSize = 21,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final String? icon;
  final double iconSize;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(double.infinity, 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      backgroundColor: primary ? libraryGreen : Colors.white,
      foregroundColor: primary ? Colors.white : libraryGreen,
      disabledForegroundColor: libraryMuted,
      disabledBackgroundColor: libraryBorder,
      side: BorderSide(color: primary ? libraryGreen : libraryBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: libraryText(context, 14, bold: true),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          trackerIcon(icon!, iconSize),
          const SizedBox(width: 10),
        ],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    ),
  );
}

Widget trackerIdentity(BuildContext context, CareTrackerData data) {
  final s = AppLocalizations.of(context);
  return LibraryCard(
    title: trackerName(data, s),
    description:
        '${data.draft.details.plant.displayName(s.localeName)}\n${data.draft.details.plant.scientificName}',
  );
}

Future<bool> saveTrackerChange(
  BuildContext context,
  CareTrackerService service,
  CareChange change,
  String summary,
) async =>
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            TrackerSavePage(service: service, change: change, summary: summary),
      ),
    ) ??
    false;

class TrackerSavePage extends StatefulWidget {
  const TrackerSavePage({
    super.key,
    required this.service,
    required this.change,
    required this.summary,
  });
  final CareTrackerService service;
  final CareChange change;
  final String summary;
  @override
  State<TrackerSavePage> createState() => _TrackerSavePageState();
}

class _TrackerSavePageState extends State<TrackerSavePage> {
  bool _busy = true, _saved = false, _finished = false;
  CareFailure? _failure;
  @override
  void initState() {
    super.initState();
    _save();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await widget.service.save(widget.change);
      if (mounted) {
        setState(() {
          _busy = false;
          _saved = true;
        });
      }
    } on CareTrackerException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failure = e.failure;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failure = CareFailure.unconfirmed;
        });
      }
    }
  }

  void _finish(bool result) {
    if (_finished) return;
    _finished = true;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final conflict = _failure == CareFailure.conflict;
    return PopScope(
      canPop: false,
      child: LibraryFormPage(
        showBack: conflict,
        title: _busy
            ? s.gardenSaving
            : _saved
            ? s.gardenSaved
            : s.gardenSaveFailed,
        onBack: () => _finish(false),
        children: [
          LibraryCard(
            title: _busy
                ? s.gardenSavingTitle
                : _saved
                ? s.gardenSavedTitle
                : conflict
                ? s.trackerConflict
                : s.gardenFailedTitle,
            description: _busy
                ? s.gardenSavingHelp
                : _saved
                ? s.gardenMockSavedHelp
                : conflict
                ? s.trackerConflictHelp
                : s.gardenFailedHelp,
          ),
          if (_busy) const LinearProgressIndicator(color: libraryGreen),
          if (_saved)
            TrackerAction(
              s.gardenContinue,
              primary: true,
              onPressed: () => _finish(true),
            ),
          if (!_busy && !_saved) ...[
            if (!conflict)
              TrackerAction(s.libraryRetry, primary: true, onPressed: _save),
            LibraryCard(
              title: s.gardenReviewChange,
              description: widget.summary,
            ),
            if (conflict)
              TrackerAction(s.back, onPressed: () => _finish(false)),
          ],
        ],
      ),
    );
  }
}
