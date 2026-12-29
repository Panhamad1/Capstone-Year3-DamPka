import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

enum LibraryMessageState { loading, empty, error }

/// Figma 220:616, 191:600 and 220:624. No request or timer lives in this widget.
class LibraryStatusScreen extends StatelessWidget {
  const LibraryStatusScreen({
    super.key,
    required this.state,
    required this.onBack,
    required this.onRefresh,
    required this.onRetry,
  });

  final LibraryMessageState state;
  final VoidCallback onBack;
  final VoidCallback onRefresh;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    const ink = Color(0xFF24382D);
    const green = Color(0xFF2E6B4F);
    const border = Color(0xFFDCE5DD);
    TextStyle text(double size, {Color color = ink, bool bold = false}) =>
        TextStyle(
          fontFamily: s.localeName == 'km' ? 'Kantumruy Pro' : 'Inter',
          fontFamilyFallback: const ['Kantumruy Pro'],
          fontSize: size,
          height: 1.5,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          color: color,
        );
    final (heading, title, explanation) = switch (state) {
      LibraryMessageState.loading => (
        s.libraryLoadingHeading,
        s.libraryLoadingTitle,
        s.libraryLoadingExplanation,
      ),
      LibraryMessageState.empty => (
        s.libraryEmptyHeading,
        s.libraryEmptyTitle,
        s.libraryEmptyExplanation,
      ),
      LibraryMessageState.error => (
        s.libraryErrorHeading,
        s.libraryErrorTitle,
        s.libraryErrorExplanation,
      ),
    };
    final outline = OutlinedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: green,
      minimumSize: const Size.fromHeight(52),
      padding: const EdgeInsets.all(12),
      side: const BorderSide(color: border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: text(14, color: green, bold: true),
    );
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F5),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 32, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton(
                      onPressed: onBack,
                      style: outline,
                      child: Text(s.back),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      header: true,
                      child: Text(heading, style: text(26, bold: true)),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 20,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: border),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(title, style: text(17, bold: true)),
                            const SizedBox(height: 10),
                            Text(
                              explanation,
                              style: text(14, color: const Color(0xFF65756B)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (state != LibraryMessageState.loading) ...[
                      const SizedBox(height: 16),
                      if (state == LibraryMessageState.empty)
                        OutlinedButton(
                          onPressed: onRefresh,
                          style: outline,
                          child: Text(s.libraryRefresh),
                        )
                      else
                        FilledButton(
                          onPressed: onRetry,
                          style: FilledButton.styleFrom(
                            backgroundColor: green,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(56),
                            padding: const EdgeInsets.all(12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: text(
                              15,
                              color: Colors.white,
                              bold: true,
                            ),
                          ),
                          child: Text(s.libraryRetry),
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
