import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// UI states only. The session service will decide which state to display.
enum AuthenticationScreenState {
  signInRequired,
  verifying,
  outsideTelegram,
  invalidLaunch,
  expiredSession,
  networkFailure,
  rateLimited,
  serverUnavailable,
  stagingTesterRequired,
}

/// Figma: AUTH 01–07 and 09; shared card, spacing and actions.
///
/// Callbacks belong to the app shell. This widget never handles credentials,
/// starts a request, or treats browsing the Library as authentication.
class AuthenticationScreen extends StatelessWidget {
  const AuthenticationScreen({
    super.key,
    required this.state,
    required this.onOpenTelegram,
    required this.onBrowseLibrary,
    this.staging = false,
  }) : message = null,
       busy = false;

  /// Reuses the Figma card and spacing for session-management messages.
  const AuthenticationScreen.message({
    super.key,
    required this.message,
    required VoidCallback onPrimary,
    required VoidCallback onSecondary,
    this.busy = false,
  }) : state = AuthenticationScreenState.signInRequired,
       staging = false,
       onOpenTelegram = onPrimary,
       onBrowseLibrary = onSecondary;

  final AuthenticationScreenState state;
  final VoidCallback onOpenTelegram;
  final VoidCallback onBrowseLibrary;
  final ({
    String title,
    String subtitle,
    String explanation,
    String primary,
    String secondary,
  })?
  message;
  final bool busy;
  final bool staging;

  static const _background = Color(0xFFF7F9F5);
  static const _green = Color(0xFF2E6B4F);
  static const _ink = Color(0xFF24382D);
  static const _muted = Color(0xFF65756B);
  static const _border = Color(0xFFDCE5DD);

  static TextStyle _text(
    double size, {
    Color color = _ink,
    FontWeight weight = FontWeight.w400,
    bool khmer = false,
  }) => TextStyle(
    fontFamily: khmer ? 'Kantumruy Pro' : 'Inter',
    fontFamilyFallback: const ['Kantumruy Pro'],
    fontSize: size,
    height: 1.5,
    fontWeight: weight,
    color: color,
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final isKhmer = strings.localeName == 'km';
    TextStyle text(
      double size, {
      Color color = _ink,
      FontWeight weight = FontWeight.w400,
      bool? khmer,
    }) => _text(size, color: color, weight: weight, khmer: khmer ?? isKhmer);
    final verifying = state == AuthenticationScreenState.verifying;
    final (title, subtitle, explanation) = message != null
        ? (message!.title, message!.subtitle, message!.explanation)
        : switch (state) {
            AuthenticationScreenState.signInRequired => (
              strings.authRequiredTitle,
              strings.authRequiredSubtitle,
              strings.authRequiredExplanation,
            ),
            AuthenticationScreenState.verifying => (
              strings.authLoadingTitle,
              strings.authLoadingSubtitle,
              strings.authLoadingExplanation,
            ),
            AuthenticationScreenState.outsideTelegram => (
              strings.authOutsideTitle,
              strings.authOutsideSubtitle,
              staging
                  ? strings.authRequiredExplanation
                  : strings.authOutsideExplanation,
            ),
            AuthenticationScreenState.invalidLaunch => (
              strings.authInvalidTitle,
              strings.authInvalidSubtitle,
              strings.authInvalidExplanation,
            ),
            AuthenticationScreenState.expiredSession => (
              strings.authExpiredTitle,
              strings.authExpiredSubtitle,
              strings.authExpiredExplanation,
            ),
            AuthenticationScreenState.networkFailure => (
              strings.authNetworkTitle,
              strings.authNetworkSubtitle,
              strings.authNetworkExplanation,
            ),
            AuthenticationScreenState.rateLimited => (
              strings.authLimitedTitle,
              strings.authLimitedSubtitle,
              strings.authLimitedExplanation,
            ),
            AuthenticationScreenState.serverUnavailable => (
              strings.authServerTitle,
              strings.authServerSubtitle,
              strings.authServerExplanation,
            ),
            AuthenticationScreenState.stagingTesterRequired => (
              strings.myGardenForbiddenHeading,
              strings.authRequiredSubtitle,
              strings.authStagingTesterRequired,
            ),
          };

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 64, 24, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'DamPka | ដាំផ្កា',
                      style: text(
                        19,
                        color: _green,
                        weight: FontWeight.w600,
                        khmer: true,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: text(26, weight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(subtitle, style: text(14, color: _muted)),
                    const SizedBox(height: 24),
                    Semantics(
                      liveRegion:
                          message != null ||
                          state != AuthenticationScreenState.signInRequired,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 20,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: _border),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              subtitle,
                              style: text(17, weight: FontWeight.w600),
                            ),
                            const SizedBox(height: 10),
                            Text(explanation, style: text(14, color: _muted)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (!verifying && !busy) ...[
                      FilledButton(
                        onPressed: onOpenTelegram,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          backgroundColor: _green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: text(
                            15,
                            color: Colors.white,
                            weight: FontWeight.w600,
                          ),
                        ),
                        child: Text(message?.primary ?? strings.openTelegram),
                      ),
                      const SizedBox(height: 12),
                    ],
                    OutlinedButton(
                      onPressed: busy ? null : onBrowseLibrary,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        backgroundColor: Colors.white,
                        foregroundColor: _green,
                        side: const BorderSide(color: _border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: text(
                          14,
                          color: _green,
                          weight: FontWeight.w600,
                        ),
                      ),
                      child: Text(message?.secondary ?? strings.browseLibrary),
                    ),
                    const SizedBox(height: 24),
                    Text(strings.privacyNote, style: text(13, color: _muted)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
