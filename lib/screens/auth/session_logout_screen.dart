import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'authentication_screen.dart';

enum SessionLogoutState {
  confirm,
  confirmAll,
  signingOut,
  signedOut,
  unconfirmed,
}

/// Figma AUTH 11–14. The gate owns requests; this widget handles no tokens.
class SessionLogoutScreen extends StatelessWidget {
  const SessionLogoutScreen({
    super.key,
    required this.state,
    required this.onPrimary,
    required this.onSecondary,
  });

  final SessionLogoutState state;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final (title, subtitle, explanation, primary, secondary) = switch (state) {
      SessionLogoutState.confirm => (
        s.logoutConfirmTitle,
        s.logoutConfirmTitle,
        s.logoutConfirmExplanation,
        s.confirmSignOut,
        s.cancel,
      ),
      SessionLogoutState.confirmAll => (
        s.logoutAllConfirmTitle,
        s.logoutAllConfirmTitle,
        s.logoutAllConfirmExplanation,
        s.confirmSignOutAll,
        s.cancel,
      ),
      SessionLogoutState.signingOut => (
        s.signingOut,
        s.signingOut,
        s.signingOutExplanation,
        s.signingOut,
        s.signingOut,
      ),
      SessionLogoutState.signedOut => (
        s.signedOutTitle,
        s.signedOutTitle,
        s.signedOutExplanation,
        s.openTelegram,
        s.browseLibrary,
      ),
      SessionLogoutState.unconfirmed => (
        s.logoutLocalTitle,
        s.logoutUnconfirmedTitle,
        s.logoutUnconfirmedExplanation,
        s.openTelegram,
        s.browseLibrary,
      ),
    };
    return AuthenticationScreen.message(
      message: (
        title: title,
        subtitle: subtitle,
        explanation: explanation,
        primary: primary,
        secondary: secondary,
      ),
      onPrimary: onPrimary,
      onSecondary: onSecondary,
      busy: state == SessionLogoutState.signingOut,
    );
  }
}
