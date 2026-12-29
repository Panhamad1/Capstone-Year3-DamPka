import 'package:flutter/material.dart';

import '../../data/models/plant_details_preview_data.dart';
import '../../l10n/app_localizations.dart';
import 'catalogue_photo.dart';
import 'library_widgets.dart';
import 'plant_credits_screen.dart';

/// Renders catalogue fields, with extra design sections in mock mode.
class PlantDetailsScreen extends StatefulWidget {
  const PlantDetailsScreen({
    super.key,
    required this.data,
    this.onPreviewAdd,
    this.onReconnect,
    this.catalogueOnly = false,
  });
  final PlantDetailsPreviewData data;
  final bool catalogueOnly;

  /// A previously viewed public profile stays read-only until refreshed.
  final VoidCallback? onReconnect;
  final VoidCallback? onPreviewAdd;

  @override
  State<PlantDetailsScreen> createState() => _PlantDetailsScreenState();
}

class _PlantDetailsScreenState extends State<PlantDetailsScreen> {
  PlantGrowthStage? _stage;

  Widget _text(String value, {double size = 13, bool bold = false}) => Text(
    value,
    style: libraryText(
      context,
      size,
      bold: bold,
      color: bold ? libraryInk : libraryMuted,
    ),
  );

  Widget _icon(String name, {double size = 21}) => Image.asset(
    'assets/plant_details_ui/$name.png',
    width: size,
    height: size,
    excludeFromSemantics: true,
  );

  Widget _section(
    String title,
    String subtitle,
    List<Widget> children, {
    String? icon,
    Color color = Colors.white,
  }) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: libraryBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[_icon(icon), const SizedBox(width: 10)],
            Expanded(child: _text(title, size: 19, bold: true)),
          ],
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 6),
          _text(subtitle),
        ],
        for (final child in children) ...[const SizedBox(height: 12), child],
      ],
    ),
  );

  Widget _care(String icon, String title, String body) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _icon(icon),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _text(title, bold: true),
            const SizedBox(height: 6),
            _text(body),
          ],
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final plant = widget.data.plant;
    final profile = widget.data.profile;
    String fact(String key, String fallback) => profile?.text(key) ?? fallback;
    final stages = widget.data.applicableStages;
    final selected = _stage ?? (stages.isEmpty ? null : stages.first);
    final stagePhotos = widget.data.referencesFor(selected);
    final generalPhoto = widget.data.generalReferenceFor(selected);
    String stageLabel(PlantGrowthStage stage) => switch (stage) {
      PlantGrowthStage.young => s.detailsYoung,
      PlantGrowthStage.active => s.detailsGrowing,
      PlantGrowthStage.flowerHarvest => s.detailsFlower,
      PlantGrowthStage.slowRest => s.detailsRest,
    };
    String careLabel(PlantCareItemType type) => switch (type) {
      PlantCareItemType.startStep => s.detailsCareStartStep,
      PlantCareItemType.careTask => s.detailsCareTask,
      PlantCareItemType.milestone => s.trackerMilestone,
      PlantCareItemType.warningSign => s.detailsCareWarningSign,
    };
    final quick = [
      ('sunlight', s.detailsSunlight, fact('light', s.detailsUnderReview)),
      ('water', s.detailsWater, fact('when_to_water', s.detailsObserve)),
      (
        'difficulty',
        s.detailsDifficulty,
        profile == null
            ? s.detailsUnderReview
            : difficultyLabel(s, plant.difficulty),
      ),
      ('edible', s.detailsEdible, fact('edible_parts', s.detailsPending)),
    ];
    return Scaffold(
      backgroundColor: libraryBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          key: PageStorageKey('details-${plant.plantId}'),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: _icon('back'),
                        label: Text(s.back),
                        style: TextButton.styleFrom(
                          foregroundColor: libraryGreen,
                          minimumSize: const Size(0, 62),
                          textStyle: libraryText(context, 14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (widget.onReconnect != null) ...[
                      Text(s.libraryCached),
                      TextButton(
                        onPressed: widget.onReconnect,
                        child: Text(s.libraryRetry),
                      ),
                    ],
                    if (!widget.catalogueOnly || profile != null)
                      LibraryCard(
                        title: profile == null
                            ? s.detailsReviewTitle
                            : s.detailsPrototypeTitle,
                        description: profile == null
                            ? s.detailsReviewBody
                            : '${s.detailsPrototypeHelp}\n${fact('approval_label', '')}\n${fact('review_notes', '')}',
                      ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: CataloguePhoto(
                        image: plant.image,
                        label: plant.displayName(s.localeName),
                        height: 200,
                        fallback: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          color: const Color(0xFFE3F0E4),
                          child: _text(
                            widget.catalogueOnly
                                ? s.libraryPhotoUnavailable
                                : s.detailsPhotoMissing,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                    if (plant.image?.caption case final caption?)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _text(caption, size: 13),
                      ),
                    const SizedBox(height: 16),
                    Semantics(
                      header: true,
                      child: Text(
                        plant.displayName(s.localeName),
                        style: libraryText(context, 28, bold: true),
                      ),
                    ),
                    _text(plant.scientificName, size: 14),
                    if (plant.acceptedNameOrAlias != null &&
                        plant.acceptedNameOrAlias != plant.scientificName)
                      _text(plant.acceptedNameOrAlias!),
                    if (!widget.catalogueOnly) _text(s.detailsNameFallback),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final label in [
                          categoryLabel(s, plant.category),
                          if (widget.catalogueOnly && plant.difficulty != null)
                            difficultyLabel(s, plant.difficulty),
                          s.detailsCatalogue,
                        ])
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE3F0E4),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: _text(label, bold: true),
                          ),
                      ],
                    ),
                    if (widget.catalogueOnly && profile == null) ...[
                      const SizedBox(height: 16),
                      _section(
                        s.detailsCare,
                        widget.data.careItems.isEmpty
                            ? s.detailsCareUnavailable
                            : '',
                        [
                          for (final item in widget.data.careItems)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _text(careLabel(item.type), bold: true),
                                _text(item.description),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _section(
                        s.detailsGrowthStages,
                        stages.isEmpty ? s.detailsGrowthStagesUnavailable : '',
                        [for (final stage in stages) _text(stageLabel(stage))],
                      ),
                    ] else ...[
                      const SizedBox(height: 16),
                      _text(s.detailsGlance, size: 19, bold: true),
                      _text(s.detailsEssentials),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final columns =
                              constraints.maxWidth < 330 ||
                                  MediaQuery.textScalerOf(context).scale(14) >
                                      21
                              ? 1
                              : 2;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final (icon, title, body) in quick)
                                SizedBox(
                                  width:
                                      (constraints.maxWidth -
                                          (columns - 1) * 12) /
                                      columns,
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(color: libraryBorder),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 34,
                                          height: 28,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE3F0E4),
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                          child: _icon(icon, size: 18),
                                        ),
                                        const SizedBox(height: 8),
                                        _text(title, bold: true),
                                        _text(body),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      LibraryCard(
                        title: s.detailsAbout,
                        description: fact('description', s.detailsAboutPending),
                      ),
                      const SizedBox(height: 16),
                      _section(s.detailsGallery, s.detailsGalleryHelp, [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final stage in stages)
                              LibraryButton(
                                stageLabel(stage),
                                compact: true,
                                selected: selected == stage,
                                onPressed: () => setState(() => _stage = stage),
                              ),
                          ],
                        ),
                        if (stagePhotos.isEmpty && generalPhoto == null)
                          Container(
                            constraints: const BoxConstraints(minHeight: 166),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF6F9F6),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.image_outlined,
                                  color: libraryMuted,
                                  size: 28,
                                ),
                                const SizedBox(height: 12),
                                _text(s.detailsStagePhotoMissing, bold: true),
                                _text(s.detailsNoReference),
                              ],
                            ),
                          ),
                        if (generalPhoto != null) ...[
                          _text(s.detailsGeneralPhotoTitle, bold: true),
                          _text(s.detailsGeneralPhotoBody),
                          CataloguePhoto(
                            image: generalPhoto,
                            label: s.detailsGeneralPhotoTitle,
                            height: 215,
                            fallback: _text(s.detailsStagePhotoMissing),
                          ),
                          CataloguePhotoCredit(photo: generalPhoto),
                        ],
                        for (final photo in stagePhotos) ...[
                          CataloguePhoto(
                            image: photo,
                            label: photo.caption ?? s.detailsReferenceGallery,
                            height: 215,
                            fallback: _text(s.detailsStagePhotoMissing),
                          ),
                          CataloguePhotoCredit(photo: photo),
                        ],
                        if (selected != null && generalPhoto == null)
                          _text(
                            '${stageLabel(selected)} · ${s.detailsReferenceGallery}',
                          ),
                        if (profile?.stages[selected] case final guidance?) ...[
                          _text(guidance.guidance),
                          _text(guidance.moistureTrigger),
                          _text(guidance.safetyOverride),
                          _text(guidance.fertilizerGuidance),
                          _text(guidance.caveat),
                        ],
                        _text(
                          profile == null
                              ? s.detailsGalleryDisclaimer
                              : s.detailsReviewedStageHelp,
                        ),
                        _text(s.detailsPhotoCreditsHelp),
                      ]),
                      const SizedBox(height: 16),
                      _section(s.detailsCare, s.detailsCareHelp, [
                        _care(
                          'sunlight_detail',
                          s.detailsSunlight,
                          fact('light', s.detailsLightPending),
                        ),
                        const Divider(color: libraryBorder),
                        _care(
                          'water_detail',
                          s.detailsWatering,
                          fact('when_to_water', s.detailsWaterPending),
                        ),
                        const Divider(color: libraryBorder),
                        _care(
                          'soil',
                          s.detailsSoil,
                          fact('soil_and_pot', s.detailsSoilPending),
                        ),
                        if (profile?.text('soil_check_method')
                            case final method?)
                          _text(method),
                        if (profile?.text('soil_exception')
                            case final exception?)
                          _text(exception),
                        if (profile?.text('soil_interval_caveat')
                            case final caveat?)
                          _text(caveat),
                      ]),
                      const SizedBox(height: 16),
                      _section(s.detailsGrowingHarvest, s.detailsApplicable, [
                        for (final (title, body) in [
                          (
                            s.detailsGrowingGuidance,
                            fact('soil_check_method', s.detailsGrowingPending),
                          ),
                          (
                            s.detailsHarvestGuidance,
                            fact('how_to_harvest', s.detailsHarvestPending),
                          ),
                          (
                            s.detailsEdible,
                            fact('edible_parts', s.detailsPending),
                          ),
                        ]) ...[
                          const Divider(color: libraryBorder),
                          _text(title, bold: true),
                          _text(body),
                        ],
                      ]),
                      const SizedBox(height: 16),
                      _text(s.detailsCommonProblems, size: 19, bold: true),
                      _text(s.detailsSymptoms),
                      const SizedBox(height: 12),
                      if (profile == null || profile.problems.isEmpty)
                        LibraryCard(
                          title: s.detailsGuidanceReview,
                          description: s.detailsProblemsReview,
                        ),
                      for (final problem in profile?.problems ?? []) ...[
                        LibraryCard(
                          title: problem.problem,
                          description:
                              '${s.detailsLikelyCause}: ${problem.likelyCause}\n${s.detailsSuggestedAction}: ${problem.fix}\n${problem.notes}',
                        ),
                      ],
                      const SizedBox(height: 16),
                      _section(s.detailsPropagation, s.detailsApplicable, [
                        LibraryCard(
                          title: fact(
                            'propagation_method',
                            s.detailsPropagationReview,
                          ),
                          description: fact(
                            'propagation_steps',
                            s.detailsPropagationPending,
                          ),
                        ),
                      ]),
                      const SizedBox(height: 16),
                      _section(
                        s.detailsSafety,
                        '',
                        [
                          _text(
                            profile == null
                                ? s.detailsHumanSafety
                                : s.detailsHumanSafetyTitle,
                            bold: profile != null,
                          ),
                          if (profile != null)
                            _text(
                              fact(
                                'human_safety_explanation',
                                fact('human_safety', s.detailsHumanSafety),
                              ),
                            ),
                          if (profile?.text('safety_avoid') case final caution?)
                            _text(caution),
                          const Divider(color: libraryBorder),
                          _text(
                            profile == null
                                ? s.detailsPetSafety
                                : s.detailsPetSafetyTitle,
                            bold: profile != null,
                          ),
                          if (profile != null)
                            _text(fact('pet_safety_status', s.detailsPending)),
                          if (profile != null)
                            _text(
                              fact(
                                'pet_safety_explanation',
                                fact('pet_safety', s.detailsPetSafety),
                              ),
                            ),
                        ],
                        icon: 'safety',
                        color: const Color(0xFFFCF0E8),
                      ),
                      const SizedBox(height: 16),
                      if (profile != null) ...[
                        _section(
                          s.trackerFertilizerGuide,
                          s.trackerFertilizerSafety,
                          [
                            for (final key in [
                              'fertilizer_beginner',
                              'fertilizer_when',
                              'fertilizer_product',
                              'fertilizer_frequency_reference',
                              'fertilizer_avoid',
                              'fertilizer_evidence',
                              'fertilizer_scope',
                            ])
                              if (profile.text(key) case final body?)
                                _text(body),
                            _text(s.trackerKeepOff, bold: true),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _section(s.detailsStarterPlan, s.trackerOnlyThisEntry, [
                          for (final item in widget.data.careItems)
                            LibraryCard(
                              title: careLabel(item.type),
                              description: item.description,
                            ),
                        ]),
                        const SizedBox(height: 16),
                      ],
                      _section(s.detailsSources, s.detailsSourcesHelp, [
                        _text(s.detailsViewSources, bold: true),
                        _text(s.detailsEvidence),
                        _text(s.detailsCreator, bold: true),
                        _text(s.detailsApprovedPhotos),
                        const Divider(color: libraryBorder),
                        if (!widget.catalogueOnly)
                          _text(s.detailsIllustrations),
                        LibraryButton(
                          s.detailsCreditsTitle,
                          onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => PlantCreditsScreen(
                                plant: plant,
                                profile: profile,
                              ),
                            ),
                          ),
                        ),
                      ], icon: 'sources'),
                      const SizedBox(height: 16),
                      _text(
                        profile == null
                            ? s.detailsPublicationNote
                            : s.detailsPrototypeHelp,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar:
          widget.onReconnect != null ||
              (widget.catalogueOnly && widget.onPreviewAdd == null)
          ? null
          : ColoredBox(
              color: Colors.white,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 18,
                  ),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 448),
                      child: Tooltip(
                        message: widget.catalogueOnly
                            ? s.detailsAdd
                            : widget.onPreviewAdd == null
                            ? s.detailsAddUnavailable
                            : s.gardenMockNotice,
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: widget.onPreviewAdd,
                            icon: _icon('add', size: 23),
                            label: Text(s.detailsAdd),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 52),
                              padding: const EdgeInsets.all(12),
                              textStyle: libraryText(context, 15, bold: true),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
