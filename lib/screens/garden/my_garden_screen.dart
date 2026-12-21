import 'package:flutter/material.dart';

import '../../data/models/my_garden_state.dart';
import '../../l10n/app_localizations.dart';
import '../auth/authentication_screen.dart';
import '../library/library_widgets.dart';

/// Figma home 23:38, empty 23:126, loading 181:94 and failure 181:103.
/// Renders only the supplied snapshot; it never reads credentials or writes data.
class MyGardenScreen extends StatelessWidget {
  const MyGardenScreen({
    super.key,
    required this.state,
    required this.onLibrary,
    required this.onEntrySelected,
    required this.onReminders,
    required this.onInfo,
    required this.onRetry,
    required this.onRefresh,
    required this.onSignIn,
    this.summaryOnly = false,
    this.savedReminders = false,
  });
  final MyGardenState state;
  final VoidCallback onLibrary;
  final ValueChanged<MyGardenEntry>? onEntrySelected;
  final VoidCallback onReminders;
  final VoidCallback onInfo;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final VoidCallback onSignIn;
  final bool summaryOnly;
  final bool savedReminders;

  @override
  Widget build(BuildContext context) {
    if (state.status == MyGardenStatus.sessionRequired) {
      return AuthenticationScreen(
        state: AuthenticationScreenState.expiredSession,
        onOpenTelegram: onSignIn,
        onBrowseLibrary: onLibrary,
      );
    }
    final ready = state.status == MyGardenStatus.ready;
    return Scaffold(
      backgroundColor: libraryBackground,
      bottomNavigationBar: ready
          ? LibraryBottomNavigation(
              selectedIndex: 1,
              onSelected: (index) {
                switch (index) {
                  case 0:
                    onLibrary();
                  case 2:
                    onReminders();
                  case 3:
                    onInfo();
                }
              },
            )
          : null,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) => RefreshIndicator(
            color: libraryGreen,
            onRefresh: onRefresh,
            child: SingleChildScrollView(
              key: const PageStorageKey('my-garden-home-scroll'),
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: viewport.maxHeight),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        ready ? 16 : 24,
                        ready ? 24 : 48,
                        ready ? 16 : 24,
                        32,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: ready ? _home(context) : _status(context),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _text(
    BuildContext context,
    String value, {
    double size = 14,
    bool bold = false,
    Color color = libraryMuted,
    bool header = false,
  }) => Semantics(
    header: header,
    child: Text(
      value,
      style: libraryText(context, size, bold: bold, color: color),
    ),
  );

  Widget _panel(
    List<Widget> children, {
    bool tinted = false,
    double radius = 16,
  }) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: tinted ? const Color(0xFFE3F0E4) : Colors.white,
      border: tinted ? null : Border.all(color: libraryBorder),
      borderRadius: BorderRadius.circular(radius),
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

  Widget _primary(BuildContext context, String label, {bool icon = false}) =>
      FilledButton(
        onPressed: onLibrary,
        style: FilledButton.styleFrom(
          backgroundColor: libraryGreen,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          textStyle: libraryText(context, 15, bold: true),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon) ...[
              Image.asset(
                'assets/garden_ui/add.png',
                width: 20,
                height: 20,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 10),
            ],
            Flexible(child: Text(label, textAlign: TextAlign.center)),
          ],
        ),
      );

  List<Widget> _home(BuildContext context) {
    final s = AppLocalizations.of(context);
    final children = <Widget>[
      _text(
        context,
        s.libraryGardenTab,
        size: 26,
        bold: true,
        color: libraryInk,
        header: true,
      ),
      _text(context, state.isEmpty ? s.myGardenJourney : s.gardenHomeHelp),
    ];
    if (state.isEmpty) {
      children.addAll([
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 154,
            height: 154,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFE3F0E4),
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/garden_ui/sprout.png',
              width: 48,
              height: 48,
              excludeFromSemantics: true,
            ),
          ),
        ),
        Text(
          s.myGardenEmptyTitle,
          textAlign: TextAlign.center,
          style: libraryText(context, 23, bold: true),
        ),
        Text(
          s.myGardenEmptyHelp,
          textAlign: TextAlign.center,
          style: libraryText(context, 14, color: libraryMuted),
        ),
        _primary(context, s.libraryBrowsePlants, icon: true),
        _panel([
          _text(context, s.myGardenMadeForYou, bold: true, color: libraryInk),
          Align(
            alignment: Alignment.centerLeft,
            child: Image.asset(
              'assets/garden_ui/leaf.png',
              width: 22,
              height: 22,
              excludeFromSemantics: true,
            ),
          ),
          _text(context, s.myGardenPlantsAppear),
        ], radius: 12),
      ]);
    } else {
      children.addAll([
        if (!summaryOnly)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE3F0E4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: _text(
              context,
              s.myGardenPreviewBadge,
              size: 13,
              bold: true,
              color: libraryGreen,
            ),
          ),
        _panel([
          LayoutBuilder(
            builder: (context, constraints) {
              final title = _text(
                context,
                s.myGardenYourGardenPlants,
                size: 19,
                bold: true,
                color: libraryInk,
              );
              final add = _primary(context, s.myGardenAdd);
              if (constraints.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(15) > 22) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [title, const SizedBox(height: 12), add],
                );
              }
              return Row(
                children: [
                  Expanded(child: title),
                  const SizedBox(width: 12),
                  add,
                ],
              );
            },
          ),
        ]),
        if (!summaryOnly || savedReminders)
          _panel([
            _text(
              context,
              s.myGardenTodayCare,
              size: 16,
              bold: true,
              color: libraryInk,
            ),
            _text(
              context,
              state.needsAttention == 0
                  ? s.myGardenNothingDue
                  : s.myGardenDueHelp,
              color: libraryGreen,
            ),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _text(
                  context,
                  '${s.myGardenOverdue}: ${state.count(GardenCheckDue.overdue)}',
                  size: 13,
                  color: libraryGreen,
                ),
                _text(
                  context,
                  '${s.myGardenDueToday}: ${state.count(GardenCheckDue.today)}',
                  size: 13,
                  color: libraryGreen,
                ),
                _text(
                  context,
                  '${s.myGardenUpcoming}: ${state.count(GardenCheckDue.upcoming)}',
                  size: 13,
                  color: libraryGreen,
                ),
              ],
            ),
            LibraryButton(s.myGardenSeeReminders, onPressed: onReminders),
          ], tinted: true),
        _text(
          context,
          '${s.gardenYourPlants} · ${state.entries.length}',
          size: 19,
          bold: true,
          color: libraryInk,
          header: true,
        ),
        _text(context, '${s.myGardenCount}: ${state.entries.length}', size: 13),
        for (final entry in state.entries) _entry(context, entry),
      ]);
    }
    return [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(height: 16),
        children[i],
      ],
    ];
  }

  Widget _entry(BuildContext context, MyGardenEntry entry) {
    final s = AppLocalizations.of(context);
    final summary = entry.summary;
    if (summary != null) {
      final nickname = summary.nickname?.trim() ?? '';
      final date = summary.startDate;
      return Material(
        key: ValueKey('garden-entry-${entry.id}'),
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onEntrySelected == null ? null : () => onEntrySelected!(entry),
          child: _panel([
            _text(
              context,
              summary.displayName,
              size: 16,
              bold: true,
              color: libraryInk,
            ),
            if (nickname.isNotEmpty) _text(context, summary.commonName??summary.plantId),
            if(summary.scientificName!=null)_text(context,summary.scientificName!),
            if (date != null)
              _text(
                context,
                '${s.gardenStartDate} · ${MaterialLocalizations.of(context).formatShortDate(date)}',
              ),
            if (summary.active == false) _text(context, s.myGardenStopped),
            if (savedReminders && entry.nextReminder != null)
              _text(
                context,
                '${s.trackerNextDue} · ${MaterialLocalizations.of(context).formatShortDate(entry.nextReminder!.dueOn)}',
              ),
          ]),
        ),
      );
    }
    final plant = entry.draft.details.plant;
    final nickname = entry.draft.nickname.trim();
    final reminder = entry.nextReminder;
    final date = reminder?.dueOn;
    final due = date == null
        ? GardenCheckDue.off
        : gardenReminderDue(date, state.today);
    final status = switch (due) {
      GardenCheckDue.off => entry.active ? s.myGardenNoTask : s.myGardenStopped,
      GardenCheckDue.overdue =>
        '${s.myGardenOverdue} · ${MaterialLocalizations.of(context).formatShortDate(date!)}',
      GardenCheckDue.today =>
        '${s.myGardenDueToday} · ${s.gardenPersonalChoice}',
      GardenCheckDue.upcoming =>
        '${reminder?.kind == GardenReminderKind.check ? s.myGardenNextCheck : s.trackerNextDue} · ${MaterialLocalizations.of(context).formatShortDate(date!)}',
    };
    return Material(
      key: ValueKey('garden-entry-${entry.id}'),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: libraryBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEntrySelected == null ? null : () => onEntrySelected!(entry),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _text(
                context,
                nickname.isEmpty ? plant.displayName(s.localeName) : nickname,
                size: 16,
                bold: true,
                color: libraryInk,
              ),
              if (nickname.isNotEmpty) ...[
                const SizedBox(height: 12),
                _text(context, plant.displayName(s.localeName), size: 13),
              ],
              const SizedBox(height: 12),
              _text(
                context,
                categoryLabel(s, plant.category),
                size: 13,
                color: libraryGreen,
              ),
              const SizedBox(height: 12),
              _text(
                context,
                due == GardenCheckDue.off
                    ? status
                    : reminder!.kind == GardenReminderKind.fertilizer
                    ? s.trackerFertilize
                    : reminder.kind == GardenReminderKind.custom
                    ? reminder.title
                    : s.myGardenCheckTask,
                size: 13,
                bold: true,
                color: libraryInk,
              ),
              const SizedBox(height: 6),
              _text(
                context,
                due == GardenCheckDue.off
                    ? (entry.active
                          ? s.myGardenSetIntervalLater
                          : s.myGardenStoppedHelp)
                    : status,
                size: 13,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _status(BuildContext context) {
    final s = AppLocalizations.of(context);
    final loading = state.status == MyGardenStatus.loading;
    final forbidden = state.status == MyGardenStatus.forbidden;
    return [
      _text(
        context,
        'DamPka | ដាំផ្កា',
        size: 18,
        bold: true,
        color: libraryInk,
      ),
      const SizedBox(height: 24),
      _text(
        context,
        loading
            ? s.myGardenLoadingHeading
            : forbidden
            ? s.myGardenForbiddenHeading
            : s.myGardenErrorHeading,
        size: 26,
        bold: true,
        color: libraryInk,
        header: true,
      ),
      const SizedBox(height: 24),
      LibraryCard(
        title: loading
            ? s.myGardenLoadingTitle
            : forbidden
            ? s.myGardenForbiddenTitle
            : s.myGardenErrorTitle,
        description: loading
            ? s.myGardenLoadingHelp
            : forbidden
            ? s.myGardenForbiddenHelp
            : s.myGardenErrorHelp,
      ),
      if (!loading) ...[
        const SizedBox(height: 24),
        LibraryButton(s.libraryRetry, primary: true, onPressed: onRetry),
      ],
      const SizedBox(height: 24),
      LibraryButton(s.browseLibrary, onPressed: onLibrary),
    ];
  }
}
