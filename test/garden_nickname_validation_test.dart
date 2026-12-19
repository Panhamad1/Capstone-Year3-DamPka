import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/data/services/garden_setup_service.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/screens/library/garden_setup_flow.dart';

import '../tool/garden_setup_mock.dart';
import 'garden_setup_flow_test.dart' show mount;
import 'library_results_flow_test.dart' as flow;

void main() {
  testWidgets(
    'Rejects 101 Unicode code points and accepts 100 after correction',
    (WidgetTester tester) async {
      final store = MockGardenSetupStore();
      final service = GardenSetupService(store);

      await mount(tester, service);

      final s = AppLocalizations.of(
        tester.element(find.byType(GardenSetupFlow)),
      );

      await flow.tap(tester, find.text(s.gardenContinuePlan));

      final nicknameField = find.byKey(const ValueKey('garden-nickname'));

      expect(nicknameField, findsOneWidget);

      final invalidNickname = '🌱' * 101;

      await tester.enterText(nicknameField, invalidNickname);

      await flow.tap(tester, find.text(s.gardenContinueConditions));

      expect(find.text(s.gardenNicknameError), findsOneWidget);
      expect(nicknameField, findsOneWidget);
      expect(store.entries, isEmpty);

      final validNickname = '🌱' * 100;

      expect(validNickname.runes.length, 100);
      expect(validNickname.length, 200);

      await tester.enterText(nicknameField, validNickname);

      await flow.tap(tester, find.text(s.gardenContinueConditions));

      expect(find.text(s.gardenNicknameError), findsNothing);
      expect(find.text(s.gardenReviewReminders), findsOneWidget);

      await flow.tap(tester, find.text(s.gardenReviewReminders));

      await flow.tap(tester, find.text(s.gardenSavePlant));

      expect(find.text(s.gardenSavedTitle), findsOneWidget);
      expect(store.entries, hasLength(1));

      final receipt = store.entries.single;

      expect(receipt.draft.nickname, validNickname);
      expect(receipt.draft.checkIntervalDays, isNull);

      await flow.closePreview(tester);
    },
  );
}
