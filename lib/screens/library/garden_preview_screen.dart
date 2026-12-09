import 'package:flutter/material.dart';

import '../../data/models/garden_setup_draft.dart';
import '../../data/models/my_garden_state.dart';
import '../../data/services/my_garden_service.dart';
import '../../data/services/care_tracker_service.dart';
import '../garden/care_tracker_flow.dart';
import '../../l10n/app_localizations.dart';
import '../garden/my_garden_screen.dart';
import '../garden/my_garden_view.dart';

/// Compatibility entry point for the existing local add-flow preview.
/// Production authentication and backend integration are intentionally separate.
class GardenPreviewScreen extends StatelessWidget {
  const GardenPreviewScreen({
    super.key,
    required this.entries,
    required this.onLibrary,
    this.service,
    this.tracker,
  });
  final List<GardenSetupReceipt> entries;
  final VoidCallback onLibrary;
  final MyGardenService? service;
  final CareTrackerService? tracker;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    void notice(String message) =>
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
    Future<void> select(MyGardenEntry entry) async {
      final care = tracker;
      if (care != null) {
        care.open(entry);
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => CareTrackerFlow(
              service: care,
              entryId: entry.id,
              onLibrary: onLibrary,
            ),
          ),
        );
        if (context.mounted && service != null) await service!.load();
        return;
      }
      final nickname = entry.draft.nickname.trim();
      final name = nickname.isEmpty
          ? entry.draft.details.plant.displayName(s.localeName)
          : nickname;
      notice('$name\n${s.myGardenTrackerPending}');
    }

    final reader = service;
    if (reader != null) {
      return MyGardenView(
        service: reader,
        onLibrary: onLibrary,
        onEntrySelected: select,
        onReminders: () => notice(s.myGardenRemindersPending),
        onInfo: () => notice(s.gardenSectionPending),
        onSignIn: () => notice(s.myGardenMockSignInHelp),
      );
    }
    return MyGardenScreen(
      state: MyGardenState(
        status: MyGardenStatus.ready,
        today: DateTime.now(),
        entries: entries
            .map((receipt) => MyGardenEntry(receipt: receipt))
            .toList(),
      ),
      onLibrary: onLibrary,
      onEntrySelected: select,
      onReminders: () => notice(s.myGardenRemindersPending),
      onInfo: () => notice(s.gardenSectionPending),
      onSignIn: () => notice(s.myGardenMockSignInHelp),
      onRetry: () {},
      onRefresh: () async {},
    );
  }
}
