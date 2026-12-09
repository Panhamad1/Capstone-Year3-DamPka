import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/screens/library/library_status_screen.dart';

import '../tool/library_preview.dart' as preview;

void main() {
  setUpAll(() async {
    for (final font in {
      'Inter': 'assets/fonts/Inter.ttf',
      'Kantumruy Pro': 'assets/fonts/KantumruyPro.ttf',
    }.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
  });

  for (final locale in ['en', 'km']) {
    for (final state in LibraryMessageState.values) {
      testWidgets(
        '${state.name} $locale follows Figma and scrolls at large text',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          var backs = 0;
          var refreshes = 0;
          var retries = 0;
          Future<void> show(Size size, double scale) async {
            tester.view.physicalSize = size;
            await tester.pumpWidget(
              MaterialApp(
                locale: Locale(locale),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: RepaintBoundary(
                  key: const ValueKey('library-capture'),
                  child: LibraryStatusScreen(
                    state: state,
                    onBack: () => backs++,
                    onRefresh: () => refreshes++,
                    onRetry: () => retries++,
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
          }

          await show(const Size(390, 844), 1);
          final context = tester.element(find.byType(LibraryStatusScreen));
          final s = AppLocalizations.of(context);
          expect(find.text(s.back), findsOneWidget);
          expect(
            find.text(s.libraryRefresh),
            state == LibraryMessageState.empty ? findsOneWidget : findsNothing,
          );
          expect(
            find.text(s.libraryRetry),
            state == LibraryMessageState.error ? findsOneWidget : findsNothing,
          );
          expect(
            tester.getTopLeft(find.byType(OutlinedButton).first),
            const Offset(16, 32),
          );
          expect(
            tester.getSize(find.byType(OutlinedButton).first),
            const Size(358, 52),
          );
          expect(tester.takeException(), isNull);
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('library-capture')),
          );
          await tester.runAsync(() async {
            final shot = await boundary.toImage();
            final bytes = await shot.toByteData(format: ui.ImageByteFormat.png);
            final file = File('build/library_review/${state.name}_$locale.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            shot.dispose();
          });

          await show(const Size(320, 480), 2);
          expect(tester.takeException(), isNull);
          final buttons = find.byWidgetPredicate(
            (w) => w is OutlinedButton || w is FilledButton,
          );
          for (var i = 0; i < buttons.evaluate().length; i++) {
            await tester.ensureVisible(buttons.at(i));
            await tester.pumpAndSettle();
            expect(
              tester.getSize(buttons.at(i)).height,
              greaterThanOrEqualTo(52),
            );
            await tester.tap(buttons.at(i));
          }
          expect(backs, 1);
          expect(refreshes, state == LibraryMessageState.empty ? 1 : 0);
          expect(retries, state == LibraryMessageState.error ? 1 : 0);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }

  testWidgets('mock replies drive loading, empty, refresh, error and retry', (
    tester,
  ) async {
    preview.main();
    await tester.pumpAndSettle();
    expect(find.text('LIBRARY PREVIEW — fake responses only'), findsOneWidget);
    expect(find.text('Loading plants'), findsOneWidget);
    // Waiting does not invent a successful response.
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('Loading plants'), findsOneWidget);
    expect(find.text('No published plants yet'), findsNothing);
    await tester.tap(find.text('Reply: empty catalogue'));
    await tester.pumpAndSettle();
    expect(find.text('No published plants yet'), findsOneWidget);
    await tester.ensureVisible(find.text('Refresh catalogue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Refresh catalogue'));
    await tester.pumpAndSettle();
    expect(find.text('Loading plants'), findsOneWidget);
    expect(find.text('Refresh catalogue'), findsNothing);
    await tester.tap(find.text('Reply: error'));
    await tester.pumpAndSettle();
    expect(find.text('Plants could not be loaded'), findsOneWidget);
    expect(find.text('No published plants yet'), findsNothing);
    await tester.ensureVisible(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Loading plants'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    await tester.tap(find.text('Reply: empty catalogue'));
    await tester.pumpAndSettle();
    expect(find.text('No published plants yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'Back exits a pending preview and reopening starts a new request',
    (tester) async {
      preview.main();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Open Library preview'), findsOneWidget);
      expect(find.byType(LibraryStatusScreen), findsNothing);
      await tester.tap(find.text('Open Library preview'));
      await tester.pumpAndSettle();
      expect(find.text('Loading plants'), findsOneWidget);
      await tester.tap(find.text('Reply: empty catalogue'));
      await tester.pumpAndSettle();
      expect(find.text('No published plants yet'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('language switch preserves the confirmed mock result', (
    tester,
  ) async {
    preview.main();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reply: error'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ខ្មែរ').last);
    await tester.pumpAndSettle();
    final s = AppLocalizations.of(
      tester.element(find.byType(LibraryStatusScreen)),
    );
    expect(s.localeName, 'km');
    expect(find.text(s.libraryErrorTitle), findsOneWidget);
    expect(find.text(s.libraryLoadingTitle), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'closing the preview during loading releases its pending request',
    (tester) async {
      preview.main();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
