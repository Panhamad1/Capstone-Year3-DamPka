import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/app_session.dart';
import '../../data/models/session_exception.dart';
import '../../data/services/session_service.dart';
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
    this.isChoosingPhoto,
    this.staging = false,
  });

  final SessionService session;
  final TelegramService telegram;
  final VoidCallback onOpenTelegram;
  final VoidCallback onBrowseLibrary;
  final bool Function()? isChoosingPhoto;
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
  bool _foreground = true;
  bool _keepPhotoRoute = false;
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
      // A system picker can hide the webview, then return the file before
      // focus comes back. Keep this route offstage through the whole trip.
      if (state == AppLifecycleState.detached) {
        _keepPhotoRoute = false;
      } else if (widget.isChoosingPhoto?.call() == true) {
        _keepPhotoRoute = true;
      }
    });
    if (_foreground && _everVerified) {
      unawaited(_signIn(verifyOnly: true));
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
        await widget.session.verifySession();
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
      setState(() {
        _keepPhotoRoute = false;
        _verifying = false;
      });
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
    if (info == null || _errorState != null || _signedOut) return prompt;
    if (widget.isChoosingPhoto == null) {
      return visible
          ? widget.authenticatedBuilder(context, info, _confirmLogout)
          : prompt;
    }
    if (!visible && !_keepPhotoRoute) return prompt;
    // Do not show a picker draft until the session has been verified again.
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: !visible,
          child: ExcludeFocus(
            excluding: !visible,
            child: widget.authenticatedBuilder(context, info, _confirmLogout),
          ),
        ),
        if (!visible) prompt,
      ],
    );
  }
}
