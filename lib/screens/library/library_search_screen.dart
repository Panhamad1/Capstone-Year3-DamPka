import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'library_widgets.dart';

class LibrarySearchScreen extends StatefulWidget {
  const LibrarySearchScreen({
    super.key,
    required this.initialQuery,
    required this.onBack,
    required this.onSearch,
    required this.onFilters,
  });
  final String initialQuery;
  final VoidCallback onBack;
  final ValueChanged<String> onSearch;
  final ValueChanged<String> onFilters;
  @override
  State<LibrarySearchScreen> createState() => _LibrarySearchScreenState();
}

class _LibrarySearchScreenState extends State<LibrarySearchScreen> {
  late final _text = TextEditingController(text: widget.initialQuery);
  bool _invalid = false;
  bool _validate() {
    final invalid = _text.text.trim().runes.length > 100;
    setState(() => _invalid = invalid);
    if (!invalid) FocusScope.of(context).unfocus();
    return !invalid;
  }

  void _submit() {
    if (_validate()) widget.onSearch(_text.text.trim());
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return LibraryFormPage(
      title: s.librarySearchTitle,
      onBack: widget.onBack,
      children: [
        Text(s.librarySearchSubtitle, style: libraryText(context, 14)),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: libraryBorder),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.libraryPlantName, style: libraryText(context, 14)),
              const SizedBox(height: 6),
              TextField(
                controller: _text,
                textInputAction: TextInputAction.search,
                style: libraryText(context, 16),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  hintText: s.librarySearchHint,
                  errorText: _invalid ? s.librarySearchTooLong : null,
                  errorMaxLines: 3,
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => _submit(),
                onChanged: (_) {
                  if (_invalid) setState(() => _invalid = false);
                },
              ),
              const SizedBox(height: 6),
              Text(s.librarySearchHelp, style: libraryText(context, 13)),
            ],
          ),
        ),
        LibraryButton(s.librarySearchAction, primary: true, onPressed: _submit),
        LibraryButton(
          s.libraryAllCategories,
          onPressed: () {
            if (_validate()) widget.onFilters(_text.text.trim());
          },
        ),
      ],
    );
  }
}
