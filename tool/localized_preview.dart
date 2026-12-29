import 'package:flutter/material.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';

/// Development-only language controls; changing locale keeps the session intact.
class LocalizedPreview extends StatefulWidget {
  const LocalizedPreview({super.key, required this.child});
  final Widget child;
  static void changeLanguage(BuildContext context, Locale locale) {
    final state = context.findAncestorStateOfType<_LocalizedPreviewState>();
    state?.setLanguage(locale);
  }

  @override
  State<LocalizedPreview> createState() => _LocalizedPreviewState();
}

class _LocalizedPreviewState extends State<LocalizedPreview> {
  Locale _locale = const Locale('en');
  void setLanguage(Locale locale) => setState(() => _locale = locale);

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: _locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Scaffold(
      appBar: AppBar(
        title: const Text('Preview language'),
        actions: [
          DropdownButton<String>(
            value: _locale.languageCode,
            items: const [
              DropdownMenuItem(value: 'en', child: Text('English')),
              DropdownMenuItem(
                value: 'km',
                child: Text(
                  'ខ្មែរ',
                  style: TextStyle(fontFamily: 'Kantumruy Pro'),
                ),
              ),
            ],
            onChanged: (code) {
              if (code != null) setState(() => _locale = Locale(code));
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: widget.child,
    ),
  );
}
