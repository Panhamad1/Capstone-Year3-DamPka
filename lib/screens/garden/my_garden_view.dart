import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/my_garden_state.dart';
import '../../data/services/my_garden_service.dart';
import 'my_garden_screen.dart';

/// Lifecycle and subscription wrapper; the caller supplies an authorized source.
class MyGardenView extends StatefulWidget {
  const MyGardenView({
    super.key,
    required this.service,
    required this.onLibrary,
    required this.onEntrySelected,
    required this.onReminders,
    required this.onInfo,
    required this.onSignIn,
    this.summaryOnly = false,
    this.savedReminders = false,
  });
  final MyGardenService service;
  final VoidCallback onLibrary;
  final ValueChanged<MyGardenEntry>? onEntrySelected;
  final VoidCallback onReminders;
  final VoidCallback onInfo;
  final VoidCallback onSignIn;
  final bool summaryOnly;
  final bool savedReminders;
  @override
  State<MyGardenView> createState() => _MyGardenViewState();
}

class _MyGardenViewState extends State<MyGardenView>
    with WidgetsBindingObserver {
  late Stream<MyGardenState> _changes;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _changes = widget.service.changes;
    unawaited(widget.service.load());
  }

  @override
  void didUpdateWidget(MyGardenView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      _changes = widget.service.changes;
      unawaited(widget.service.load());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      widget.service.lock();
      return;
    }
    if (state == AppLifecycleState.resumed &&
        mounted &&
        (ModalRoute.of(context)?.isCurrent ?? true)) {
      unawaited(widget.service.load());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<MyGardenState>(
    stream: _changes,
    initialData: widget.service.state,
    builder: (context, _) => MyGardenScreen(
      state: widget.service.state,
      onLibrary: widget.onLibrary,
      onEntrySelected: widget.onEntrySelected,
      onReminders: widget.onReminders,
      onInfo: widget.onInfo,
      onSignIn: widget.onSignIn,
      onRetry: () => unawaited(widget.service.load()),
      onRefresh: widget.service.load,
      summaryOnly: widget.summaryOnly,
      savedReminders: widget.savedReminders,
    ),
  );
}
