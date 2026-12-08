// Development-only gallery. Run: flutter run -d chrome -t tool/auth_preview.dart
import 'package:flutter/material.dart';
import 'package:smart_plant_companion/screens/auth/authentication_screen.dart';

import 'localized_preview.dart';

void main() => runApp(const _AuthPreview());

class _AuthPreview extends StatelessWidget {
  const _AuthPreview();

  @override
  Widget build(BuildContext context) => LocalizedPreview(
    child: DefaultTabController(
      length: AuthenticationScreenState.values.length,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('UI preview — no sign-in requests'),
            bottom: TabBar(
              isScrollable: true,
              tabs: [
                for (final state in AuthenticationScreenState.values)
                  Tab(text: state.name),
              ],
            ),
          ),
          body: TabBarView(
            children: AuthenticationScreenState.values.map((state) {
              void explain(String text) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(text)));
              }

              return AuthenticationScreen(
                state: state,
                onOpenTelegram: () => explain(
                  'Preview only. Opening Telegram will be wired next.',
                ),
                onBrowseLibrary: () => explain(
                  'Preview only. Public Library navigation will be wired later.',
                ),
              );
            }).toList(),
          ),
        ),
      ),
    ),
  );
}
