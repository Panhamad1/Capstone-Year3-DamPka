import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/auth_preview.dart' as layout_preview;
import '../tool/session_preview.dart' as session_preview;
import '../tool/logout_preview.dart' as logout_preview;

void main() {
  testWidgets('logout preview opens a mock account with real logout controls', (
    tester,
  ) async {
    logout_preview.main();
    await tester.pumpAndSettle();
    expect(find.text('LOGOUT PREVIEW — fake responses only'), findsOneWidget);
    expect(find.text('Telegram session active'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Sign out everywhere'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('layout gallery opens with matching tabs and pages', (
    tester,
  ) async {
    layout_preview.main();
    await tester.pumpAndSettle();
    expect(find.text('Sign in to view your garden'), findsOneWidget);
    expect(tester.widget<TabBar>(find.byType(TabBar)).tabs, hasLength(8));
    expect(tester.takeException(), isNull);
  });

  testWidgets('session harness opens outside Telegram safely', (tester) async {
    session_preview.main();
    await tester.pumpAndSettle();
    expect(find.text('Please open through Telegram'), findsOneWidget);
    expect(find.text('TEST HARNESS — fake responses only'), findsOneWidget);
    expect(find.text('limited'), findsOneWidget);
    expect(find.text('expired'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
