import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/app_session.dart';
import '../../data/models/session_exception.dart';
import '../../data/services/session_service.dart';
import '../../l10n/app_localizations.dart';
import '../../platform/telegram_service.dart';
import 'authentication_screen.dart';
import 'session_logout_screen.dart';

/// Connects the Figma UI to the existing service without exposing its token.
/// The parent owns/disposes the service and provides the next public/private UI.
class AuthenticationGate extends StatefulWidget {
  const AuthenticationGate({
    super.key,
    required this.session,
    required this.telegram,
    required this.onOpenTelegram,
    required this.onBrowseLibrary,
    required this.authenticatedBuilder,
    this.staging = false,
  });

  final SessionService session;
  final TelegramService telegram;
  final VoidCallback onOpenTelegram;
  final VoidCallback onBrowseLibrary;
  final bool staging;
  final Widget Function(BuildContext, SessionInfo, void Function(bool))
  authenticatedBuilder;

  @override
  State<AuthenticationGate> createState() => _AuthenticationGateState();
}

class _AuthenticationGateState extends State<AuthenticationGate>
    with WidgetsBindingObserver {
  bool _verifying = true;
  AuthenticationScreenState? _errorState;
  Timer? _expiry;
  bool _requestInFlight = false;
  bool _everVerified = false;
  bool _verifyAgain = false;
  bool _foreground = true;
  SessionLogoutState? _logoutState;
  bool _signedOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Display the loading screen before notifying Telegram that UI is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_signIn());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    setState(() {
      _foreground = state == AppLifecycleState.resumed;
    });
    if (_foreground && _everVerified) {
      if (_requestInFlight) {
        _verifyAgain = true;
      } else {
        unawaited(_signIn(verifyOnly: true));
      }
    }
  }

  Future<void> _signIn({bool verifyOnly = false}) async {
    if (_requestInFlight || _signedOut) return;
    _requestInFlight = true;
    _expiry?.cancel();
    setState(() {
      _verifying = true;
      _errorState = null;
      _logoutState = null;
    });
    try {
      if (!verifyOnly) widget.telegram.ready();
      if (verifyOnly || widget.session.sessionInfo != null) {
        // If Telegram was hidden and reopened during a slow check, do not
        // reveal the app on a response that predates the latest return.
        do {
          _verifyAgain = false;
          await widget.session.verifySession();
        } while (mounted && _foreground && _verifyAgain);
      } else {
        final launch = widget.telegram.initData;
        if (launch.isEmpty) {
          if (mounted) {
            setState(() {
              _verifying = false;
              _errorState = AuthenticationScreenState.outsideTelegram;
            });
          }
          return;
        }
        await widget.session.signIn(launch);
      }
      if (!mounted) return;
      final info = widget.session.sessionInfo;
      if (info == null) {
        setState(() {
          _verifying = false;
          _errorState = AuthenticationScreenState.expiredSession;
          _logoutState = null;
        });
        return;
      }
      _expiry = Timer(info.expiresAt.difference(DateTime.now()), () {
        if (!mounted) return;
        setState(() {
          _verifying = false;
          _errorState = AuthenticationScreenState.expiredSession;
          _logoutState = null;
        });
      });
      _everVerified = true;
      setState(() => _verifying = false);
    } on SessionException catch (error) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _errorState = switch (error.code) {
          'open_in_telegram' => AuthenticationScreenState.outsideTelegram,
          'network_error' ||
          'network_timeout' => AuthenticationScreenState.networkFailure,
          'session_rate_limited' => AuthenticationScreenState.rateLimited,
          'invalid_session' => AuthenticationScreenState.expiredSession,
          'staging_tester_required' =>
            AuthenticationScreenState.stagingTesterRequired,
          'reopen_telegram' ||
          'launch_already_used' ||
          'invalid_or_expired_telegram_data' ||
          'telegram_signature_invalid' ||
          'invalid_telegram_user' ||
          'duplicate_fields' => AuthenticationScreenState.invalidLaunch,
          _ => AuthenticationScreenState.serverUnavailable,
        };
      });
    } catch (_) {
      // Never show raw JS/network errors, launch data, or credentials.
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _errorState = AuthenticationScreenState.serverUnavailable;
      });
    } finally {
      _requestInFlight = false;
    }
  }

  void _confirmLogout(bool allSessions) {
    if (_requestInFlight || _signedOut || widget.session.sessionInfo == null) {
      return;
    }
    setState(
      () => _logoutState = allSessions
          ? SessionLogoutState.confirmAll
          : SessionLogoutState.confirm,
    );
  }

  Future<void> _logout(bool allSessions) async {
    if (_requestInFlight || _signedOut) return;
    _expiry?.cancel();
    _signedOut = true;
    _everVerified = false;
    _requestInFlight = true;
    setState(() => _logoutState = SessionLogoutState.signingOut);
    // The service clears its credential synchronously before the network await.
    try {
      await widget.session.logout(allSessions: allSessions);
      if (mounted) setState(() => _logoutState = SessionLogoutState.signedOut);
    } catch (_) {
      // Never claim server revocation after a timeout, error or lost response.
      if (mounted) {
        setState(() => _logoutState = SessionLogoutState.unconfirmed);
      }
    } finally {
      _requestInFlight = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _expiry?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.session.sessionInfo;
    final logout = _logoutState;
    if (_foreground && logout != null) {
      final confirming =
          logout == SessionLogoutState.confirm ||
          logout == SessionLogoutState.confirmAll;
      return SessionLogoutScreen(
        state: logout,
        onPrimary: confirming
            ? () => unawaited(_logout(logout == SessionLogoutState.confirmAll))
            : widget.onOpenTelegram,
        onSecondary: confirming
            ? () => setState(() => _logoutState = null)
            : widget.onBrowseLibrary,
      );
    }
    final visible = _foreground && !_verifying && _errorState == null;
    final prompt = AuthenticationScreen(
      staging: widget.staging,
      state:
          _errorState ??
          (_verifying || !_foreground
              ? AuthenticationScreenState.verifying
              : AuthenticationScreenState.signInRequired),
      onOpenTelegram: widget.onOpenTelegram,
      onBrowseLibrary: widget.onBrowseLibrary,
    );
    if (info == null || _errorState != null || _signedOut || !_everVerified) {
      return prompt;
    }
    // Telegram can lose focus for a picker, keyboard, or external link. Keep
    // the navigator mounted but inaccessible until the same user is verified.
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          key: ValueKey(info.userId),
          offstage: !visible,
          child: ExcludeFocus(
            excluding: !visible,
            child: TickerMode(
              enabled: visible,
              child: widget.authenticatedBuilder(context, info, _confirmLogout),
            ),
          ),
        ),
        if (!visible)
          Scaffold(
            body: Center(
              child: CircularProgressIndicator(
                semanticsLabel: AppLocalizations.of(context)
                    .authLoadingSubtitle,
              ),
            ),
          ),
      ],
    );
  }
}
