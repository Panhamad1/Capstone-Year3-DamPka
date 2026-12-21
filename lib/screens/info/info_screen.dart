import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../garden/care_tracker_widgets.dart';
import '../library/library_widgets.dart';

class InfoScreen extends StatelessWidget {
  const InfoScreen({
    super.key,
    required this.onTabSelected,
    required this.onAccount,
    required this.onLanguage,
    required this.onSync,
    required this.onSources,
    this.onTutorial,
  });
  final ValueChanged<int> onTabSelected;
  final VoidCallback onAccount, onLanguage, onSync, onSources;
  final VoidCallback? onTutorial;
  Widget _icon(String name, double size) => Image.asset(
    'assets/capstone_ui/$name.png',
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: libraryBackground,
      bottomNavigationBar: LibraryBottomNavigation(
        selectedIndex: 3,
        onSelected: onTabSelected,
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.libraryInfoTab,
                    style: libraryText(
                      context,
                      28,
                      bold: true,
                      color: libraryInk,
                    ),
                  ),
                  const SizedBox(height: 8),
                  trackerText(context, s.infoSubtitle, size: 13),
                  const SizedBox(height: 16),
                  TrackerAction(s.accountPrivacyTitle, onPressed: onAccount),
                  const SizedBox(height: 8),
                  TrackerAction(s.infoLanguage, onPressed: onLanguage),
                  const SizedBox(height: 8),
                  TrackerAction(s.infoSync, onPressed: onSync),
                  const SizedBox(height: 16),
                  TrackerPanel(
                    title: 'DamPka | ដាំផ្កា',
                    description: s.infoAbout,
                    children: [
                      _icon('leaf', 26),
                      const SizedBox(height: 12),
                      trackerText(
                        context,
                        s.infoTabs,
                        size: 13,
                        color: libraryGreen,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    s.infoCommunity,
                    style: libraryText(context, 17, bold: true),
                  ),
                  const SizedBox(height: 12),
                  TrackerPanel(
                    title: s.infoTelegram,
                    description: s.infoCommunityHelp,
                    tinted: true,
                    children: [
                      _icon('telegram', 24),
                      const SizedBox(height: 12),
                      TrackerAction(s.infoOpenTutorials, onPressed: onTutorial),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TrackerAction(s.infoCredits, onPressed: onSources),
                  TrackerPanel(
                    description: s.infoCreditsHelp,
                    children: [_icon('book', 21)],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBF0E8),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _icon('warning', 23),
                        const SizedBox(height: 12),
                        trackerText(
                          context,
                          s.infoDisclaimer,
                          bold: true,
                          color: libraryInk,
                        ),
                        const SizedBox(height: 8),
                        trackerText(context, s.infoDisclaimerHelp, size: 13),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  TrackerPanel(
                    title: s.infoConfirmedCloud,
                    description: s.infoCloudHelp,
                    children: [_icon('shield', 21)],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
