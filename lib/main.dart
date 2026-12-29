import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'data/services/session_service.dart';
import 'l10n/app_localizations.dart';
import 'platform/hosting_inset.dart';
import 'platform/mini_app_link.dart';
import 'platform/session_api.dart';
import 'platform/telegram_service.dart';
import 'platform/plant_library_api.dart';
import 'screens/app/capstone_home.dart';
import 'screens/auth/authentication_gate.dart';
import 'screens/auth/session_destination_screen.dart';

void main() => runApp(const MyApp());

/// Production creates real adapters; tests inject services with mocked HTTP.
class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.session,
    this.telegram,
    this.openTelegram,
    this.locale = const Locale('en'),
    this.staging = const bool.fromEnvironment('CAPSTONE_STAGING'),
  });
  static const productionCandidate = bool.fromEnvironment(
    'CAPSTONE_PRODUCTION_CANDIDATE',
  );

  final SessionService? session;
  final TelegramService? telegram;
  final Future<bool> Function()? openTelegram;
  final Locale locale;
  final bool staging;
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final _hostingInset = hostingInset();
  late final SessionService _session =
      widget.session ??
      SessionService(
        api: SessionApi(
          client: http.Client(),
          functionsBaseUrl: _fullApp ? _appBase : null,
        ),
      );
  late final _catalogueClient = http.Client();
  late final _catalogue = PlantLibraryApi(
    client: _catalogueClient,
    functionsBaseUrl: _appBase,
    allowLocalPreview: widget.staging,
  );
  bool get _fullApp => widget.staging || MyApp.productionCandidate;
  late final Uri _appBase = widget.staging
      ? (kIsWeb ? Uri.base.resolve('/') : Uri.parse('http://127.0.0.1:7357/'))
      : Uri.parse(
          'https://kugffyrzcegwykinenjs.supabase.co/functions/v1/capstone/',
        );
  late Locale _locale = widget.locale;
  @override
  void didUpdateWidget(MyApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locale != widget.locale) _locale = widget.locale;
  }

  late final TelegramService _telegram =
      widget.telegram ?? createTelegramService();
  @override
  void dispose() {
    if (widget.session == null) _session.dispose();
    _catalogueClient.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'DamPka | ដាំផ្កា',
    locale: _locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (context, child) => StreamBuilder<double>(
      stream: _hostingInset,
      builder: (context, snapshot) => ColoredBox(
        color: Colors.white,
        child: Padding(
          padding: EdgeInsets.only(bottom: snapshot.data ?? 0),
          child: child,
        ),
      ),
    ),
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E6B4F)),
      fontFamily: 'Inter',
      fontFamilyFallback: const ['Kantumruy Pro'],
    ),
    home: _fullApp
        ? CapstoneHome(
            staging: widget.staging,
            session: _session,
            telegram: _telegram,
            catalogue: _catalogue,
            openTelegram:
                widget.staging &&
                    const bool.fromEnvironment('CAPSTONE_STAGING_TELEGRAM_LINK')
                ? openStagingDamPkaMiniApp
                : MyApp.productionCandidate
                ? (widget.openTelegram ?? openDamPkaMiniApp)
                : null,
            onLanguage: (locale) => setState(() => _locale = locale),
          )
        : _AppHome(
            session: _session,
            telegram: _telegram,
            openTelegram: widget.openTelegram ?? openDamPkaMiniApp,
          ),
  );
}

class _AppHome extends StatefulWidget {
  const _AppHome({
    required this.session,
    required this.telegram,
    required this.openTelegram,
  });
  final SessionService session;
  final TelegramService telegram;
  final Future<bool> Function() openTelegram;
  @override
  State<_AppHome> createState() => _AppHomeState();
}

class _AppHomeState extends State<_AppHome> {
  bool _publicLibrary = false;
  Future<void> _openTelegram() async {
    bool opened;
    try {
      opened = await widget.openTelegram();
    } catch (_) {
      opened = false;
    }
    if (!mounted || opened) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).telegramLinkFailed)),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      // Keep the gate mounted so Back never consumes launch data again, and a
      // late response cannot replace the user's public destination.
      Offstage(
        offstage: _publicLibrary,
        child: AuthenticationGate(
          session: widget.session,
          telegram: widget.telegram,
          onOpenTelegram: () => unawaited(_openTelegram()),
          onBrowseLibrary: () => setState(() => _publicLibrary = true),
          authenticatedBuilder: (context, info, logout) =>
              SessionDestinationScreen(
                verified: true,
                onAction: () => setState(() => _publicLibrary = true),
                onSignOut: () => logout(false),
                onSignOutAll: () => logout(true),
              ),
        ),
      ),
      if (_publicLibrary)
        SessionDestinationScreen(
          verified: false,
          onAction: () => setState(() => _publicLibrary = false),
        ),
    ],
  );
}
