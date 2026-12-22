import 'package:flutter/material.dart';

import '../../data/services/session_service.dart';
import '../../l10n/app_localizations.dart';
import '../../platform/garden_photo_picker.dart';
import '../../platform/plant_library_api.dart';
import '../../platform/telegram_service.dart';
import '../auth/authentication_gate.dart';
import 'capstone_shell.dart';

/// Capstone app with the verified-session gate shared by both environments.
class CapstoneHome extends StatefulWidget {
  const CapstoneHome({
    super.key,
    required this.session,
    required this.telegram,
    required this.catalogue,
    required this.onLanguage,
    this.openTelegram,
    this.staging = false,
  });
  final SessionService session;
  final TelegramService telegram;
  final PlantLibraryApi catalogue;
  final ValueChanged<Locale> onLanguage;
  final Future<bool> Function()? openTelegram;
  final bool staging;
  @override
  State<CapstoneHome> createState() => _CapstoneHomeState();
}

class _CapstoneHomeState extends State<CapstoneHome> {
  bool _public = false;
  bool _choosingPhoto = false;
  String? _selected;
  Future<void> _openTelegram() async {
    final opened = await widget.openTelegram?.call() ?? false;
    if (!mounted || opened) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).telegramLinkFailed)),
    );
  }

  Future<PickedGardenPhoto?> _pickPhoto() async {
    _choosingPhoto = true;
    try {
      return await pickGardenPhoto();
    } finally {
      _choosingPhoto = false;
    }
  }

  void _signIn(String? id) => setState(() {
    _selected = id;
    _public = false;
  });
  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (widget.staging)
        Material(
          color: const Color(0xFFFFE9AC),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Text(
                  AppLocalizations.of(context).stagingBanner,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ),
        ),
      Expanded(
        child: Stack(
          children: [
            Offstage(
              offstage: _public,
              child: AuthenticationGate(
                session: widget.session,
                telegram: widget.telegram,
                isChoosingPhoto: () => _choosingPhoto,
                staging: widget.staging,
                onOpenTelegram: _openTelegram,
                onBrowseLibrary: () => setState(() => _public = true),
                authenticatedBuilder: (context, info, logout) => CapstoneShell(
                  catalogue: widget.catalogue,
                  session: widget.session,
                  privateEnabled: true,
                  pickPhoto: _pickPhoto,
                  onSignIn: _signIn,
                  onLogout: logout,
                  onLanguage: widget.onLanguage,
                  initialPlantId: _selected,
                  onInitialPlantOpened: () => _selected = null,
                ),
              ),
            ),
            if (_public)
              CapstoneShell(
                catalogue: widget.catalogue,
                session: widget.session,
                privateEnabled: false,
                onSignIn: _signIn,
                onLogout: (_) {},
                onLanguage: widget.onLanguage,
              ),
          ],
        ),
      ),
    ],
  );
}
