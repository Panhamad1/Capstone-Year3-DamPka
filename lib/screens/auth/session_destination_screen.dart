import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Minimal destinations based on Figma's account and catalogue-failure cards.
/// No catalogue request is implemented; this must never imply an empty list.
class SessionDestinationScreen extends StatelessWidget {
  const SessionDestinationScreen({
    super.key,
    required this.verified,
    required this.onAction,
    this.onSignOut,
    this.onSignOutAll,
  });
  final bool verified;
  final VoidCallback onAction;
  final VoidCallback? onSignOut;
  final VoidCallback? onSignOutAll;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    const green = Color(0xFF2E6B4F);
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F5),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 64, 24, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'DamPka | ដាំផ្កា',
                      style: TextStyle(
                        fontFamily: 'Kantumruy Pro',
                        fontSize: 19,
                        height: 1.5,
                        color: green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Semantics(
                      header: true,
                      child: Text(
                        verified
                            ? strings.accountPrivacyTitle
                            : strings.libraryUnavailableTitle,
                        style: TextStyle(
                          fontFamily: strings.localeName == 'km'
                              ? 'Kantumruy Pro'
                              : 'Inter',
                          fontSize: 26,
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF24382D),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFDCE5DD)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            verified
                                ? strings.sessionActiveTitle
                                : strings.libraryUnavailableStatus,
                            style: const TextStyle(
                              fontSize: 17,
                              height: 1.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            verified
                                ? strings.sessionLogoutExplanation
                                : strings.libraryUnavailableExplanation,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: Color(0xFF65756B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    OutlinedButton(
                      onPressed: onAction,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: verified ? green : Colors.white,
                        foregroundColor: verified ? Colors.white : green,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        verified ? strings.browseLibrary : strings.back,
                      ),
                    ),
                    if (verified) ...[
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: onSignOut,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          backgroundColor: Colors.white,
                          foregroundColor: green,
                          side: const BorderSide(color: Color(0xFFDCE5DD)),
                          padding: const EdgeInsets.all(14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(strings.signOut),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: onSignOutAll,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          backgroundColor: Colors.white,
                          foregroundColor: green,
                          side: const BorderSide(color: Color(0xFFDCE5DD)),
                          padding: const EdgeInsets.all(14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(strings.signOutAll),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        strings.privacyNote,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Color(0xFF65756B),
                        ),
                      ),
                    ],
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
