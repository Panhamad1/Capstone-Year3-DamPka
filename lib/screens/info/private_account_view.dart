import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../auth/session_destination_screen.dart';
import '../garden/care_tracker_widgets.dart';

class PrivateAccountView extends StatefulWidget {
  const PrivateAccountView({
    super.key,
    required this.verify,
    required this.logout,
    required this.onSignedOut,
    required this.onLibrary,
  });
  final Future<void> Function() verify;
  final Future<void> Function(bool all) logout;
  final VoidCallback onSignedOut, onLibrary;
  @override
  State<PrivateAccountView> createState() => _PrivateAccountViewState();
}

class _PrivateAccountViewState extends State<PrivateAccountView>
    with WidgetsBindingObserver {
  late Future<void> _verified;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _verified = Future.sync(widget.verify);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => setState(
    () => _verified = state == AppLifecycleState.resumed
        ? Future.sync(widget.verify)
        : Completer<void>().future,
  );
  Future<void> _logout(bool all) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.logout(all);
      if (mounted) widget.onSignedOut();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = AppLocalizations.of(context).infoLogoutUnconfirmed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _verified,
    builder: (context, snapshot) {
      final s = AppLocalizations.of(context);
      if (snapshot.connectionState != ConnectionState.done || _busy) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(s.myGardenStagingSessionHelp),
                TrackerAction(s.browseLibrary, onPressed: widget.onLibrary),
              ],
            ),
          ),
        );
      }
      return Column(
        children: [
          if (_error != null)
            Padding(padding: const EdgeInsets.all(16), child: Text(_error!)),
          Expanded(
            child: SessionDestinationScreen(
              verified: true,
              onAction: widget.onLibrary,
              onSignOut: () => _logout(false),
              onSignOutAll: () => _logout(true),
            ),
          ),
        ],
      );
    },
  );
}
