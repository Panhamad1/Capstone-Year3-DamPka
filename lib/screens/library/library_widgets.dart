import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

const libraryGreen = Color(0xFF2E6B4F);
const libraryInk = Color(0xFF24382D);
const libraryMuted = Color(0xFF65756B);
const libraryBorder = Color(0xFFDCE5DD);
const libraryBackground = Color(0xFFF7F9F5);

TextStyle libraryText(
  BuildContext context,
  double size, {
  bool bold = false,
  Color color = libraryInk,
}) => TextStyle(
  fontFamily: AppLocalizations.of(context).localeName == 'km'
      ? 'Kantumruy Pro'
      : 'Inter',
  fontFamilyFallback: const ['Kantumruy Pro'],
  fontSize: size,
  height: 1.5,
  letterSpacing: 0,
  fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
  color: color,
);

String categoryLabel(AppLocalizations s, String? value) => switch (value) {
  'Indoor (on table)' => s.libraryCategoryTable,
  'Indoor (on floor)' => s.libraryCategoryFloor,
  'Balcony (edible / herb)' => s.libraryCategoryEdible,
  'Balcony (flowers/vines)' => s.libraryCategoryFlowers,
  'Other' => s.libraryCategoryOther,
  _ => s.libraryAllPlants,
};

String difficultyLabel(AppLocalizations s, String? value) => switch (value) {
  'Easy' => s.libraryEasy,
  'Medium' => s.libraryMedium,
  'Hard' => s.libraryHard,
  _ => s.libraryAllDifficulties,
};

class LibraryButton extends StatelessWidget {
  const LibraryButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.primary = false,
    this.selected = false,
    this.compact = false,
  });
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  final bool selected;
  final bool compact;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: primary
            ? libraryGreen
            : selected
            ? const Color(0xFFE4F0E5)
            : Colors.white,
        foregroundColor: primary ? Colors.white : libraryGreen,
        minimumSize: Size(
          compact ? 0 : double.infinity,
          compact
              ? 46
              : primary
              ? 56
              : 52,
        ),
        padding: const EdgeInsets.all(12),
        side: BorderSide(
          color: primary || selected ? libraryGreen : libraryBorder,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: libraryText(context, primary ? 15 : 14, bold: true),
      ),
      child: Text(label, textAlign: TextAlign.center),
    ),
  );
}

class LibrarySelectionCard extends StatelessWidget {
  const LibrarySelectionCard({
    super.key,
    required this.label,
    required this.value,
  });
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: libraryBorder),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: libraryText(context, 14)),
        const SizedBox(height: 6),
        Text(value, style: libraryText(context, 16)),
        const SizedBox(height: 6),
        Text(
          AppLocalizations.of(context).libraryCurrentSelection,
          style: libraryText(context, 13),
        ),
      ],
    ),
  );
}

class LibraryCard extends StatelessWidget {
  const LibraryCard({
    super.key,
    required this.title,
    required this.description,
  });
  final String title;
  final String description;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: libraryBorder),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: libraryText(context, 17, bold: true)),
        const SizedBox(height: 10),
        Text(description, style: libraryText(context, 14, color: libraryMuted)),
      ],
    ),
  );
}

/// Shared Figma form layout; bottom actions remain above keyboard/safe insets.
class LibraryFormPage extends StatelessWidget {
  const LibraryFormPage({
    super.key,
    required this.title,
    required this.onBack,
    required this.children,
    this.bottomAction,
    this.showBack = true,
    this.bottomNavigation,
  });
  final String title;
  final VoidCallback onBack;
  final List<Widget> children;
  final Widget? bottomAction;
  final bool showBack;
  final Widget? bottomNavigation;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: libraryBackground,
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
                  if (showBack)
                    LibraryButton(
                      AppLocalizations.of(context).back,
                      onPressed: onBack,
                    ),
                  if (showBack) const SizedBox(height: 16),
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: libraryText(context, 26, bold: true),
                    ),
                  ),
                  for (final child in children) ...[
                    const SizedBox(height: 16),
                    child,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    bottomNavigationBar:
        bottomNavigation ??
        (bottomAction == null
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    20 + MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 448),
                      child: SizedBox(
                        width: double.infinity,
                        child: bottomAction,
                      ),
                    ),
                  ),
                ),
              )),
  );
}

class LibraryBottomNavigation extends StatelessWidget {
  const LibraryBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: Container(
        constraints: const BoxConstraints(minHeight: 88),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: libraryBorder)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, label, asset) in [
              (0, s.libraryTab, 'library'),
              (1, s.libraryGardenTab, 'garden'),
              (2, s.libraryRemindersTab, 'reminders'),
              (3, s.libraryInfoTab, 'info'),
            ])
              Expanded(
                child: Semantics(
                  selected: index == selectedIndex,
                  child: TextButton(
                    onPressed: () => onSelected(index),
                    style: TextButton.styleFrom(
                      foregroundColor: libraryMuted,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 8,
                      ),
                      backgroundColor: index == selectedIndex
                          ? const Color(0xFFEDF5EC)
                          : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/library_ui/$asset.png',
                          width: 24,
                          height: 24,
                          color: index == selectedIndex
                              ? libraryGreen
                              : libraryMuted,
                          excludeFromSemantics: true,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: libraryText(
                            context,
                            13,
                            color: index == selectedIndex
                                ? libraryGreen
                                : libraryMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
