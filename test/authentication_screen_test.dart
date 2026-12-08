import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/screens/auth/authentication_screen.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Real fonts are needed to check Khmer wrapping and capture the actual UI.
    for (final entry in {
      'Inter': 'assets/fonts/Inter.ttf',
      'Kantumruy Pro': 'assets/fonts/KantumruyPro.ttf',
    }.entries) {
      final loader = FontLoader(entry.key)
        ..addFont(
          Future.value(
            ByteData.sublistView(await File(entry.value).readAsBytes()),
          ),
        );
      await loader.load();
    }
  });

  Future<void> show(
    WidgetTester tester,
    AuthenticationScreenState state, {
    Size size = const Size(390, 844),
    double scale = 1,
    Locale locale = const Locale('en'),
    VoidCallback? openTelegram,
    VoidCallback? browseLibrary,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('capture'),
        child: MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          debugShowCheckedModeBanner: false,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: AuthenticationScreen(
            state: state,
            onOpenTelegram: openTelegram ?? () {},
            onBrowseLibrary: browseLibrary ?? () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('AUTH_CAPTURE')) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('capture')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/auth_review/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets(
    'outsideTelegram en: dedicated copy, actions and accessible scrolling',
    (tester) async {
      var opens = 0;
      var browses = 0;
      await show(
        tester,
        AuthenticationScreenState.outsideTelegram,
        locale: const Locale('en'),
        openTelegram: () => opens++,
        browseLibrary: () => browses++,
      );
      expect(find.text("Please open through Telegram"), findsOneWidget);
      expect(
        find.text(
          "Telegram sign-in is unavailable in this window. Reopen the Mini App from @dampka_bot. The public plant library does not require a garden session.",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to view your garden'), findsNothing);
      await capture(tester, 'outsideTelegram_en');
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(OutlinedButton));
      expect(opens, 1);
      expect(browses, 1);
      await show(
        tester,
        AuthenticationScreenState.outsideTelegram,
        locale: const Locale('en'),
        size: const Size(320, 480),
        scale: 2,
      );
      final button = find.byType(OutlinedButton);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'outsideTelegram km: dedicated copy, actions and accessible scrolling',
    (tester) async {
      var opens = 0;
      var browses = 0;
      await show(
        tester,
        AuthenticationScreenState.outsideTelegram,
        locale: const Locale('km'),
        openTelegram: () => opens++,
        browseLibrary: () => browses++,
      );
      expect(find.text("សូមបើកតាម Telegram"), findsOneWidget);
      expect(
        find.text(
          "មិនអាចចូលគណនីតាម Telegram ក្នុងផ្ទាំងនេះបានទេ។ សូមបើក Mini App ម្ដងទៀតពី @dampka_bot។ បណ្ណាល័យរុក្ខជាតិសាធារណៈមិនតម្រូវឱ្យចូលគណនីសួនទេ។",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to view your garden'), findsNothing);
      await capture(tester, 'outsideTelegram_km');
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(OutlinedButton));
      expect(opens, 1);
      expect(browses, 1);
      await show(
        tester,
        AuthenticationScreenState.outsideTelegram,
        locale: const Locale('km'),
        size: const Size(320, 480),
        scale: 2,
      );
      final button = find.byType(OutlinedButton);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'invalidLaunch en: dedicated copy, actions and accessible scrolling',
    (tester) async {
      var opens = 0;
      var browses = 0;
      await show(
        tester,
        AuthenticationScreenState.invalidLaunch,
        locale: const Locale('en'),
        openTelegram: () => opens++,
        browseLibrary: () => browses++,
      );
      expect(find.text("Unable to verify sign-in"), findsOneWidget);
      expect(
        find.text(
          "This Telegram launch could not be verified, has expired, or has already been used. Close DamPka and reopen it from the bot for a fresh sign-in.",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to view your garden'), findsNothing);
      await capture(tester, 'invalidLaunch_en');
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(OutlinedButton));
      expect(opens, 1);
      expect(browses, 1);
      await show(
        tester,
        AuthenticationScreenState.invalidLaunch,
        locale: const Locale('en'),
        size: const Size(320, 480),
        scale: 2,
      );
      final button = find.byType(OutlinedButton);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'invalidLaunch km: dedicated copy, actions and accessible scrolling',
    (tester) async {
      var opens = 0;
      var browses = 0;
      await show(
        tester,
        AuthenticationScreenState.invalidLaunch,
        locale: const Locale('km'),
        openTelegram: () => opens++,
        browseLibrary: () => browses++,
      );
      expect(find.text("មិនអាចផ្ទៀងផ្ទាត់បាន"), findsOneWidget);
      expect(
        find.text(
          "ការបើកតាម Telegram នេះមិនអាចផ្ទៀងផ្ទាត់បាន បានផុតកំណត់ ឬត្រូវបានប្រើរួចហើយ។ សូមបិទ DamPka ហើយបើកម្ដងទៀតពីបុត ដើម្បីចូលគណនីថ្មី។",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to view your garden'), findsNothing);
      await capture(tester, 'invalidLaunch_km');
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(OutlinedButton));
      expect(opens, 1);
      expect(browses, 1);
      await show(
        tester,
        AuthenticationScreenState.invalidLaunch,
        locale: const Locale('km'),
        size: const Size(320, 480),
        scale: 2,
      );
      final button = find.byType(OutlinedButton);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'expiredSession en: dedicated copy, actions and accessible scrolling',
    (tester) async {
      var opens = 0;
      var browses = 0;
      await show(
        tester,
        AuthenticationScreenState.expiredSession,
        locale: const Locale('en'),
        openTelegram: () => opens++,
        browseLibrary: () => browses++,
      );
      expect(find.text("Please sign in again"), findsOneWidget);
      expect(
        find.text(
          "Your session expired or was revoked. Private garden information is locked. Reopen DamPka from Telegram to sign in again.",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to view your garden'), findsNothing);
      await capture(tester, 'expiredSession_en');
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(OutlinedButton));
      expect(opens, 1);
      expect(browses, 1);
      await show(
        tester,
        AuthenticationScreenState.expiredSession,
        locale: const Locale('en'),
        size: const Size(320, 480),
        scale: 2,
      );
      final button = find.byType(OutlinedButton);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'expiredSession km: dedicated copy, actions and accessible scrolling',
    (tester) async {
      var opens = 0;
      var browses = 0;
      await show(
        tester,
        AuthenticationScreenState.expiredSession,
        locale: const Locale('km'),
        openTelegram: () => opens++,
        browseLibrary: () => browses++,
      );
      expect(find.text("សូមចូលគណនីម្ដងទៀត"), findsOneWidget);
      expect(
        find.text(
          "វគ្គចូលគណនីរបស់អ្នកបានផុតកំណត់ ឬត្រូវបានដកសិទ្ធិ។ ព័ត៌មានសួនឯកជនត្រូវបានចាក់សោ។ សូមបើក DamPka ម្ដងទៀតតាម Telegram ដើម្បីចូលគណនី។",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to view your garden'), findsNothing);
      await capture(tester, 'expiredSession_km');
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(OutlinedButton));
      expect(opens, 1);
      expect(browses, 1);
      await show(
        tester,
        AuthenticationScreenState.expiredSession,
        locale: const Locale('km'),
        size: const Size(320, 480),
        scale: 2,
      );
      final button = find.byType(OutlinedButton);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'networkFailure en: dedicated copy, actions and accessible scrolling',
    (tester) async {
      var opens = 0;
      var browses = 0;
      await show(
        tester,
        AuthenticationScreenState.networkFailure,
        locale: const Locale('en'),
        openTelegram: () => opens++,
        browseLibrary: () => browses++,
      );
      expect(find.text("Unable to connect"), findsOneWidget);
      expect(
        find.text(
          "We could not confirm sign-in. Check your connection, then reopen DamPka from Telegram. We will not automatically repeat a possibly completed sign-in.",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to view your garden'), findsNothing);
      await capture(tester, 'networkFailure_en');
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(OutlinedButton));
      expect(opens, 1);
      expect(browses, 1);
      await show(
        tester,
        AuthenticationScreenState.networkFailure,
        locale: const Locale('en'),
        size: const Size(320, 480),
        scale: 2,
      );
      final button = find.byType(OutlinedButton);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'networkFailure km: dedicated copy, actions and accessible scrolling',
    (tester) async {
      var opens = 0;
      var browses = 0;
      await show(
        tester,
        AuthenticationScreenState.networkFailure,
        locale: const Locale('km'),
        openTelegram: () => opens++,
        browseLibrary: () => browses++,
      );
      expect(find.text("មិនអាចភ្ជាប់បាន"), findsOneWidget);
      expect(
        find.text(
          "មិនអាចបញ្ជាក់ការចូលគណនីបានទេ។ សូមពិនិត្យការតភ្ជាប់ រួចបើក DamPka ម្ដងទៀតតាម Telegram។ យើងនឹងមិនសាកល្បងការចូលគណនីដែលអាចបានបញ្ចប់រួចម្ដងទៀតដោយស្វ័យប្រវត្តិទេ។",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to view your garden'), findsNothing);
      await capture(tester, 'networkFailure_km');
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(OutlinedButton));
      expect(opens, 1);
      expect(browses, 1);
      await show(
        tester,
        AuthenticationScreenState.networkFailure,
        locale: const Locale('km'),
        size: const Size(320, 480),
        scale: 2,
      );
      final button = find.byType(OutlinedButton);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'rateLimited en: dedicated copy, actions and accessible scrolling',
    (tester) async {
      var opens = 0;
      var browses = 0;
      await show(
        tester,
        AuthenticationScreenState.rateLimited,
        locale: const Locale('en'),
        openTelegram: () => opens++,
        browseLibrary: () => browses++,
      );
      expect(find.text("Please wait a moment"), findsOneWidget);
      expect(
        find.text(
          "Please wait before trying again, then reopen DamPka from Telegram. No private garden data is available in this state.",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to view your garden'), findsNothing);
      await capture(tester, 'rateLimited_en');
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(OutlinedButton));
      expect(opens, 1);
      expect(browses, 1);
      await show(
        tester,
        AuthenticationScreenState.rateLimited,
        locale: const Locale('en'),
        size: const Size(320, 480),
        scale: 2,
      );
      final button = find.byType(OutlinedButton);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'rateLimited km: dedicated copy, actions and accessible scrolling',
    (tester) async {
      var opens = 0;
      var browses = 0;
      await show(
        tester,
        AuthenticationScreenState.rateLimited,
        locale: const Locale('km'),
        openTelegram: () => opens++,
        browseLibrary: () => browses++,
      );
      expect(find.text("សូមរង់ចាំបន្តិច"), findsOneWidget);
      expect(
        find.text(
          "សូមរង់ចាំមុនពេលព្យាយាមម្ដងទៀត រួចបើក DamPka តាម Telegram។ មិនអាចមើលព័ត៌មានសួនឯកជនក្នុងស្ថានភាពនេះបានទេ។",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to view your garden'), findsNothing);
      await capture(tester, 'rateLimited_km');
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(OutlinedButton));
      expect(opens, 1);
      expect(browses, 1);
      await show(
        tester,
        AuthenticationScreenState.rateLimited,
        locale: const Locale('km'),
        size: const Size(320, 480),
        scale: 2,
      );
      final button = find.byType(OutlinedButton);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'serverUnavailable en: dedicated copy, actions and accessible scrolling',
    (tester) async {
      var opens = 0;
      var browses = 0;
      await show(
        tester,
        AuthenticationScreenState.serverUnavailable,
        locale: const Locale('en'),
        openTelegram: () => opens++,
        browseLibrary: () => browses++,
      );
      expect(find.text("Please try again later"), findsOneWidget);
      expect(
        find.text(
          "DamPka could not complete verification. Please try again later by reopening the Mini App. Your private records remain protected.",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to view your garden'), findsNothing);
      await capture(tester, 'serverUnavailable_en');
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(OutlinedButton));
      expect(opens, 1);
      expect(browses, 1);
      await show(
        tester,
        AuthenticationScreenState.serverUnavailable,
        locale: const Locale('en'),
        size: const Size(320, 480),
        scale: 2,
      );
      final button = find.byType(OutlinedButton);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'serverUnavailable km: dedicated copy, actions and accessible scrolling',
    (tester) async {
      var opens = 0;
      var browses = 0;
      await show(
        tester,
        AuthenticationScreenState.serverUnavailable,
        locale: const Locale('km'),
        openTelegram: () => opens++,
        browseLibrary: () => browses++,
      );
      expect(find.text("សូមព្យាយាមម្ដងទៀតពេលក្រោយ"), findsOneWidget);
      expect(
        find.text(
          "DamPka មិនអាចបញ្ចប់ការផ្ទៀងផ្ទាត់បានទេ។ សូមព្យាយាមពេលក្រោយដោយបើក Mini App ម្ដងទៀត។ កំណត់ត្រាឯកជនរបស់អ្នកនៅតែត្រូវបានការពារ។",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to view your garden'), findsNothing);
      await capture(tester, 'serverUnavailable_km');
      await tester.tap(find.byType(FilledButton));
      await tester.tap(find.byType(OutlinedButton));
      expect(opens, 1);
      expect(browses, 1);
      await show(
        tester,
        AuthenticationScreenState.serverUnavailable,
        locale: const Locale('km'),
        size: const Size(320, 480),
        scale: 2,
      );
      final button = find.byType(OutlinedButton);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('sign-in matches copy and keeps actions separate', (
    tester,
  ) async {
    var opens = 0;
    var browses = 0;
    await show(
      tester,
      AuthenticationScreenState.signInRequired,
      openTelegram: () => opens++,
      browseLibrary: () => browses++,
    );
    expect(find.text('Sign in to view your garden'), findsOneWidget);
    expect(find.text('Your garden is private'), findsNWidgets(2));
    expect(
      tester.getSize(find.byType(FilledButton)).height,
      greaterThanOrEqualTo(56),
    );
    expect(
      tester.getSize(find.byType(OutlinedButton)).height,
      greaterThanOrEqualTo(52),
    );
    await capture(tester, 'sign_in');
    await tester.tap(find.byType(FilledButton));
    expect(opens, 1);
    expect(browses, 0);
    await tester.tap(find.byType(OutlinedButton));
    expect(browses, 1);
    expect(opens, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading stays pending and allows public browsing', (
    tester,
  ) async {
    var browses = 0;
    await show(
      tester,
      AuthenticationScreenState.verifying,
      browseLibrary: () => browses++,
    );
    expect(find.text('Verifying your identity'), findsOneWidget);
    expect(find.text('Connecting securely'), findsNWidgets(2));
    expect(find.byType(FilledButton), findsNothing);
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('Connecting securely'), findsNWidgets(2));
    await capture(tester, 'loading');
    await tester.tap(find.byType(OutlinedButton));
    expect(browses, 1);
    expect(tester.takeException(), isNull);
  });

  for (final state in [
    AuthenticationScreenState.signInRequired,
    AuthenticationScreenState.verifying,
  ]) {
    testWidgets('$state wraps and scrolls with large text on a small phone', (
      tester,
    ) async {
      await show(tester, state, size: const Size(320, 480), scale: 2);
      expect(tester.takeException(), isNull);
      final note = find.text('Your garden stays private.');
      await tester.ensureVisible(note);
      await tester.pumpAndSettle();
      expect(note.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final state in [
    AuthenticationScreenState.signInRequired,
    AuthenticationScreenState.verifying,
  ]) {
    testWidgets('$state supports Khmer and large text', (tester) async {
      await show(
        tester,
        state,
        locale: const Locale('km'),
        size: const Size(320, 480),
        scale: 2,
      );
      expect(
        find.text(
          state == AuthenticationScreenState.verifying
              ? 'កំពុងផ្ទៀងផ្ទាត់គណនី'
              : 'ចូលគណនីដើម្បីមើលសួន',
        ),
        findsOneWidget,
      );
      expect(find.text('Connecting securely'), findsNothing);
      final note = find.text('សួនរបស់អ្នកជាឯកជន។');
      await tester.ensureVisible(note);
      await tester.pumpAndSettle();
      expect(note.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
