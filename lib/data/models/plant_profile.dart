import 'plant_details_preview_data.dart';

class PlantReference {
  const PlantReference(this.url, this.supports, this.notes);
  final Uri url;
  final String supports, notes;
}

class PlantProblem {
  const PlantProblem(
    this.problem,
    this.likelyCause,
    this.fix,
    this.source,
    this.notes,
  );
  final String problem, likelyCause, fix, notes;
  final Uri source;
}

class PlantStageGuidance {
  const PlantStageGuidance(
    this.guidance,
    this.moistureTrigger,
    this.safetyOverride,
    this.fertilizerGuidance,
    this.caveat,
    this.source,
  );
  final String guidance,
      moistureTrigger,
      safetyOverride,
      fertilizerGuidance,
      caveat;
  final Uri source;
}

class PlantProfile {
  PlantProfile({
    required Map<String, String> fields,
    required List<PlantReference> sources,
    required List<PlantProblem> problems,
    required Map<PlantGrowthStage, PlantStageGuidance> stages,
  }) : fields = Map.unmodifiable(fields),
       sources = List.unmodifiable(sources),
       problems = List.unmodifiable(problems),
       stages = Map.unmodifiable(stages);
  final Map<String, String> fields;
  final List<PlantReference> sources;
  final List<PlantProblem> problems;
  final Map<PlantGrowthStage, PlantStageGuidance> stages;
  String? text(String key) {
    final value = fields[key];
    return value == null || value.trim().isEmpty ? null : value;
  }

  factory PlantProfile.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['fields'] is! Map<String, dynamic> ||
        value['sources'] is! List ||
        value['problems'] is! List ||
        value['stages'] is! List) {
      throw const FormatException('Invalid plant profile');
    }
    final fields = value['fields'] as Map<String, dynamic>,
        sources = value['sources'] as List,
        problems = value['problems'] as List,
        stages = value['stages'] as List;
    if (fields.length > 40 ||
        fields.values.any((v) => v is! String || v.runes.length > 16000) ||
        sources.length > 100 ||
        problems.length > 20 ||
        stages.length > 4) {
      throw const FormatException('Invalid profile bounds');
    }
    String text(Map<String, dynamic> row, String key) {
      final v = row[key];
      if (v is! String || v.runes.length > 16000) {
        throw const FormatException('Invalid profile text');
      }
      return v;
    }

    Map<String, dynamic> row(Object? v) {
      if (v is! Map<String, dynamic>) {
        throw const FormatException('Invalid profile row');
      }
      return v;
    }

    Uri url(Map<String, dynamic> row, String key) {
      final raw = text(row, key), uri = Uri.tryParse(raw);
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty ||
          RegExp(r'\s').hasMatch(raw)) {
        throw const FormatException('Invalid source URL');
      }
      return uri;
    }

    final guidance = <PlantGrowthStage, PlantStageGuidance>{};
    for (final v in stages) {
      final r = row(v), id = text(r, 'stage_id');
      final stage = PlantGrowthStage.values.firstWhere(
        (s) => s.id == id,
        orElse: () => throw const FormatException('Invalid stage'),
      );
      if (guidance.containsKey(stage)) {
        throw const FormatException('Duplicate stage');
      }
      guidance[stage] = PlantStageGuidance(
        text(r, 'guidance'),
        text(r, 'moisture_trigger'),
        text(r, 'safety_override'),
        text(r, 'fertilizer_guidance'),
        text(r, 'caveat'),
        url(r, 'source_url'),
      );
    }
    return PlantProfile(
      fields: fields.cast<String, String>(),
      sources: [
        for (final v in sources)
          PlantReference(
            url(row(v), 'url'),
            text(row(v), 'supports'),
            text(row(v), 'notes'),
          ),
      ],
      problems: [
        for (final v in problems)
          PlantProblem(
            text(row(v), 'problem'),
            text(row(v), 'likely_cause'),
            text(row(v), 'fix'),
            url(row(v), 'source_url'),
            text(row(v), 'notes'),
          ),
      ],
      stages: guidance,
    );
  }
}
