/// Only the four Figma examples. These are not published Supabase records.
/// No care research, catalogue photo approval or image rights are asserted here.
const libraryMockPlants = [
  {
    'plant_id': 'PLANT-001',
    'common_name': 'Devil’s Ivy / Pothos',
    'scientific_name': 'Epipremnum aureum',
    'accepted_name_or_alias': null,
    'khmer_name': null,
    'category': 'Indoor (on table)',
    'difficulty': 'Easy',
    'image': null,
  },
  {
    'plant_id': 'PLANT-002',
    'common_name': 'Snake Plant',
    'scientific_name': 'Sansevieria trifasciata',
    'accepted_name_or_alias': 'Dracaena trifasciata',
    'khmer_name': null,
    'category': 'Indoor (on floor)',
    'difficulty': 'Easy',
    'image': null,
  },
  {
    'plant_id': 'PLANT-006',
    'common_name': 'Mint',
    'scientific_name': 'Mentha spp.',
    'accepted_name_or_alias': null,
    'khmer_name': null,
    'category': 'Balcony (edible / herb)',
    'difficulty': 'Easy',
    'image': null,
  },
  {
    'plant_id': 'PLANT-030',
    'common_name': "Chili Pepper / Bird's Eye Chili",
    'scientific_name': 'Capsicum frutescens',
    'accepted_name_or_alias': null,
    'khmer_name': null,
    'category': 'Balcony (edible / herb)',
    'difficulty': 'Medium',
    'image': null,
  },
];

Map<String, dynamic> libraryMockResponse(Map<String, dynamic> request) {
  final query = (request['query'] as String).toLowerCase();
  final matches = libraryMockPlants
      .where(
        (plant) =>
            (request['category'] == null ||
                plant['category'] == request['category']) &&
            (request['difficulty'] == null ||
                plant['difficulty'] == request['difficulty']) &&
            [
              'common_name',
              'scientific_name',
              'accepted_name_or_alias',
              'khmer_name',
            ].any((key) => plant[key]?.toLowerCase().contains(query) ?? false),
      )
      .toList();
  final offset = request['offset'] as int;
  final limit = request['limit'] as int;
  return {
    'success': true,
    'data': {
      'plants': matches.skip(offset).take(limit).toList(),
      'catalogue_available': true,
      'total_matches': matches.length,
      'limit': limit,
      'offset': offset,
      'next_offset': offset + limit < matches.length ? offset + limit : null,
    },
  };
}
