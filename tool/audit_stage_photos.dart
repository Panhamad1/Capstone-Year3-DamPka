import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:smart_plant_companion/platform/plant_library_api.dart';

// Public reads only. Write the report after all profiles have been parsed.
Future<void> main() async {
  final client = http.Client();
  final api = PlantLibraryApi(
    client: client,
    functionsBaseUrl: Uri.parse(
      'https://kugffyrzcegwykinenjs.supabase.co/functions/v1/capstone/',
    ),
  );
  final rows = <String>[
    'Plant,Name,Scientific name,Stage,Reference,Creator,Licence,Original,Licence link,Photo ID',
  ];
  var exact = 0;
  var general = 0;
  var reused = 0;
  var missing = 0;
  try {
    final page = await api.listPlants(limit: 30);
    if (page.totalMatches != 30 || page.plants.length != 30) {
      throw StateError('Expected 30 published plants');
    }
    for (final plant in page.plants) {
      final data = await api.getPlantDetails(plant.plantId);
      if (data == null ||
          data.profile == null ||
          data.applicableStages.isEmpty ||
          plant.image == null) {
        throw StateError('Incomplete profile ${plant.plantId}');
      }
      for (final stage in data.applicableStages) {
        final photos = data.referencesFor(stage);
        final reuse =
            photos.isNotEmpty && identical(photos.first, data.plant.image);
        final photo = photos.isEmpty
            ? data.generalReferenceFor(stage)
            : photos.first;
        if (photo == null) {
          missing++;
        } else if (photos.isEmpty) {
          general++;
        } else {
          if (reuse) {
            reused++;
          } else {
            exact++;
          }
        }
        if (photo != null && photo.licenceUrl == null) {
          stderr.writeln('Review licence link ${plant.plantId} ${stage.id}');
        }
        rows.add(
          [
                plant.plantId,
                plant.commonName,
                plant.scientificName,
                stage.id,
                photo == null
                    ? 'Missing'
                    : photos.isEmpty
                    ? 'General - stage needed'
                    : reuse
                    ? 'Reviewed main - flower or fruit'
                    : 'Stage',
                photo?.creator,
                photo?.licence,
                photo?.sourcePageUrl,
                photo?.licenceUrl,
                photo?.photoId,
              ]
              .map((v) => '"${(v?.toString() ?? '').replaceAll('"', '""')}"')
              .join(','),
        );
      }
    }
  } finally {
    client.close();
  }
  final output = File('docs/audit/current/stage-photos.csv');
  await output.parent.create(recursive: true);
  await output.writeAsString("${rows.join('\n')}\n");
  stdout.writeln(
    'Stage: $exact, reused: $reused, general: $general, missing: $missing',
  );
  if (missing > 0) exitCode = 1;
}
