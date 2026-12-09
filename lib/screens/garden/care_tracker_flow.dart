import 'package:flutter/material.dart';

import '../../data/models/care_tracker_data.dart';
import '../../data/models/my_garden_state.dart';
import '../../data/services/care_tracker_service.dart';
import '../../l10n/app_localizations.dart';
import '../auth/authentication_screen.dart';
import '../library/plant_details_screen.dart';
import 'my_garden_screen.dart';
import 'care_tracker_home.dart';

/// All private editor routes stay inside this guard. A mock session lock
/// removes the entire nested Navigator, including unsaved private text fields.
class CareTrackerFlow extends StatefulWidget {
  const CareTrackerFlow({
    super.key,
    required this.service,
    required this.entryId,
    required this.onLibrary,
  });
  final CareTrackerService service;
  final String entryId;
  final VoidCallback onLibrary;
  @override
  State<CareTrackerFlow> createState() => _CareTrackerFlowState();
}

class _CareTrackerFlowState extends State<CareTrackerFlow>
    with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();
  late final _changes = widget.service.changes;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.service.refresh();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<void>(
    stream: _changes,
    builder: (context, _) {
      final s = AppLocalizations.of(context);
      final access = widget.service.access;
      if (access == CareTrackerAccess.expired) {
        return AuthenticationScreen(
          state: AuthenticationScreenState.expiredSession,
          onOpenTelegram: () => ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(s.myGardenMockSignInHelp))),
          onBrowseLibrary: widget.onLibrary,
        );
      }
      if (access == CareTrackerAccess.forbidden) {
        return MyGardenScreen(
          state: MyGardenState(
            status: MyGardenStatus.forbidden,
            today: widget.service.now,
          ),
          onLibrary: widget.onLibrary,
          onEntrySelected: (_) {},
          onReminders: () {},
          onInfo: () {},
          onRetry: () {},
          onRefresh: () async {},
          onSignIn: () {},
        );
      }
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final nav = _navigator.currentState;
          if (nav != null && nav.canPop()) {
            await nav.maybePop();
          } else if (context.mounted) {
            Navigator.of(context).pop();
          }
        },
        child: Navigator(
          key: _navigator,
          onGenerateRoute: (_) => MaterialPageRoute(
            builder: (c) => CareTrackerHome(
              service: widget.service,
              entryId: widget.entryId,
              onBack: () => Navigator.of(context).pop(),
              onLibrary: widget.onLibrary,
              onPlantInfo: (data) => Navigator.of(c).push<void>(
                MaterialPageRoute(
                  builder: (_) => PlantDetailsScreen(data: data.draft.details),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
