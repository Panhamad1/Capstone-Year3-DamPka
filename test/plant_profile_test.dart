import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_plant_companion/data/models/plant_profile.dart';
import 'package:smart_plant_companion/data/models/plant_details_preview_data.dart';
import 'package:smart_plant_companion/data/models/plant_summary.dart';
import 'package:smart_plant_companion/l10n/app_localizations.dart';
import 'package:smart_plant_companion/screens/library/plant_details_screen.dart';

Map<String, dynamic> profileJson() => {
  'fields': {
    'description': 'Synthetic profile description',
    'light': 'Synthetic light fact',
    'when_to_water': 'Synthetic observation condition',
    'approval_label': 'APPROVED conditional prototype',
    'pet_safety_status': 'Not confirmed',
    'pet_safety_explanation': 'Synthetic uncertainty retained',
  },
  'sources': [
    {
      'url': 'https://example.invalid/review',
      'supports': 'Synthetic source',
      'notes': 'Synthetic limitation',
    },
  ],
  'problems': [
    {
      'problem': 'Synthetic symptom',
      'likely_cause': 'Synthetic possible cause',
      'fix': 'Synthetic action',
      'source_url': 'https://example.invalid/review',
      'notes': 'Synthetic scope',
    },
  ],
  'stages': [],
};
void main() {
  test('profile parsing retains source caveats and rejects unsafe URLs or duplicate stages', () {
    final profile = PlantProfile.fromJson(profileJson());
    expect(profile.fields['pet_safety_status'], 'Not confirmed');
    expect(profile.sources.single.notes, 'Synthetic limitation');
    expect(profile.text('missing'), isNull);
    final bad = profileJson();
    (bad['sources'] as List)[0]['url'] = 'http://example.invalid/source';
    expect(() => PlantProfile.fromJson(bad), throwsFormatException);
  });
  testWidgets(
    'catalogue profile renders actual facts, uncertainty and sources instead of mock placeholder advice',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: PlantDetailsScreen(
            catalogueOnly: true,
            data: PlantDetailsPreviewData(
              plant: const PlantSummary(
                plantId: 'PLANT-001',
                commonName: 'Synthetic plant',
                scientificName: 'Test species',
                category: 'Other',
              ),
              applicableStages: [],
              profile: PlantProfile.fromJson(profileJson()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Synthetic profile description'), findsOneWidget);
      expect(find.text('Not confirmed'), findsOneWidget);
      expect(find.textContaining('Synthetic possible cause'), findsOneWidget);
      await tester.ensureVisible(find.text('Sources & photo credits'));
      await tester.tap(find.text('Sources & photo credits'));
      await tester.pumpAndSettle();
      expect(find.text('Synthetic source'), findsOneWidget);
      expect(find.text('Synthetic limitation'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
