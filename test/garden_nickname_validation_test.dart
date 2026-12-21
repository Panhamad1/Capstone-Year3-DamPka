import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/data/services/garden_setup_service.dart';

import '../tool/garden_setup_mock.dart';
import 'garden_setup_flow_test.dart' show mount, strings;
import 'library_results_flow_test.dart' show closePreview, tap;

void main() {
  testWidgets('nickname accepts exactly 100 Unicode code points', (
    tester,
  ) async {
    final store = MockGardenSetupStore();
    await mount(tester, GardenSetupService(store));
    final labels = strings(tester);
    await tap(tester, find.text(labels.gardenContinuePlan));

    final field = find.byKey(const ValueKey('garden-nickname'));
    await tester.enterText(field, '🌱' * 101);
    await tap(tester, find.text(labels.gardenContinueConditions));
    expect(find.text(labels.gardenNicknameError), findsOneWidget);
    expect(field, findsOneWidget);
    expect(store.entries, isEmpty);

    final nickname = '🌱' * 100;
    await tester.enterText(field, nickname);
    await tap(tester, find.text(labels.gardenContinueConditions));
    await tap(tester, find.text(labels.gardenReviewReminders));
    await tap(tester, find.text(labels.gardenSavePlant));

    final saved = store.entries.single.draft;
    expect(saved.nickname, nickname);
    expect(saved.checkIntervalDays, isNull);
    await closePreview(tester);
  });
}
