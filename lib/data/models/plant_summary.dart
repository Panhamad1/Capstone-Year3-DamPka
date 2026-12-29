/// Public filter values approved for the Plant Library contract.
const plantLibraryCategories = [
  'Indoor (on table)',
  'Indoor (on floor)',
  'Balcony (edible / herb)',
  'Balcony (flowers/vines)',
  'Other',
];

const plantLibraryDifficulties = ['Easy', 'Medium', 'Hard'];

/// Public card data, not a care plan or proof of publication approval.
/// The server must enforce publication and photo eligibility before responding.
class PlantSummary {
  const PlantSummary({
    required this.plantId,
    required this.commonName,
    required this.scientificName,
    required this.category,
    this.acceptedNameOrAlias,
    this.khmerName,
    this.difficulty,
    this.image,
  });

  final String plantId;
  final String commonName;
  final String scientificName;
  final String? acceptedNameOrAlias;
  final String? khmerName;
  final String category;
  final String? difficulty;
  final PlantLibraryImage? image;

  /// Scientific names and identifiers are never translated.
  String displayName(String languageCode) =>
      languageCode == 'km' && khmerName != null && khmerName!.trim().isNotEmpty
      ? khmerName!
      : commonName;

  factory PlantSummary.fromJson(Map<String, dynamic> json) {
    final category = _requiredText(json, 'category');
    final difficulty = _nullableText(json, 'difficulty');
    final image = json['image'];
    if (!plantLibraryCategories.contains(category) ||
        (difficulty != null &&
            !plantLibraryDifficulties.contains(difficulty)) ||
        !json.containsKey('image') ||
        (image != null && image is! Map<String, dynamic>)) {
      throw const FormatException('Invalid public plant response');
    }
    return PlantSummary(
      plantId: _requiredText(json, 'plant_id'),
      commonName: _requiredText(json, 'common_name'),
      scientificName: _requiredText(json, 'scientific_name'),
      acceptedNameOrAlias: _nullableText(json, 'accepted_name_or_alias'),
      khmerName: _nullableText(json, 'khmer_name'),
      category: category,
      difficulty: difficulty,
      image: image == null
          ? null
          : PlantLibraryImage.fromJson(image as Map<String, dynamic>),
    );
  }
}

/// The backend supplies an eligible image-file URL, separate from its source page.
/// HTTPS parsing does not establish image rights or trusted storage ownership.
class PlantLibraryImage {
  const PlantLibraryImage({
    required this.photoId,
    required this.url,
    required this.creator,
    required this.licence,
    required this.sourcePageUrl,
    this.caption,
  });

  /// PostgreSQL bigint remains a string to avoid precision loss on Flutter Web.
  final String photoId;
  final Uri url;
  final String creator;
  final String licence;
  final Uri sourcePageUrl;
  final String? caption;

  Uri? get licenceUrl {
    // The reviewed orchid article prints its licence on the first page.
    if (licence == 'CC BY (version unspecified)' &&
        sourcePageUrl.toString() ==
            'https://journalcra.com/sites/default/files/issue-pdf/22031.pdf#page=4') {
      return sourcePageUrl.replace(fragment: 'page=1');
    }
    // The author dedicated the Okra photo on its Commons file page.
    if (licence == 'Public domain' &&
        sourcePageUrl.host == 'commons.wikimedia.org') {
      return sourcePageUrl.replace(fragment: 'Licensing');
    }
    if (licence == 'CC0') {
      return Uri.https('creativecommons.org', '/publicdomain/zero/1.0/');
    }
    final match = RegExp(
      r'^CC (BY(?:-SA|-NC(?:-SA)?)?) ([234]\.\d)(?: (de|us))?$',
    ).firstMatch(licence);
    if (match == null) return null;
    final jurisdiction = match[3] == null ? '' : '${match[3]}/';
    return Uri.https(
      'creativecommons.org',
      '/licenses/${match[1]!.toLowerCase()}/${match[2]}/$jurisdiction',
    );
  }

  factory PlantLibraryImage.fromJson(Map<String, dynamic> json) {
    final photoId = _requiredText(json, 'photo_id');
    final id = BigInt.tryParse(photoId);
    if (!RegExp(r'^[1-9][0-9]*$').hasMatch(photoId) ||
        id == null ||
        id > BigInt.parse('9223372036854775807')) {
      throw const FormatException('Invalid public photo identifier');
    }
    return PlantLibraryImage(
      photoId: photoId,
      url: _httpsUrl(json, 'url'),
      creator: _requiredText(json, 'creator'),
      licence: _requiredText(json, 'licence'),
      sourcePageUrl: _httpsUrl(json, 'source_page_url'),
      caption: json.containsKey('caption')
          ? _requiredText(json, 'caption')
          : null,
    );
  }
}

String _requiredText(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw const FormatException('Invalid public catalogue text');
  }
  return value;
}

String? _nullableText(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (!json.containsKey(key) || (value != null && value is! String)) {
    throw const FormatException('Invalid nullable catalogue text');
  }
  return value as String?;
}

Uri _httpsUrl(Map<String, dynamic> json, String key) {
  final value = _requiredText(json, key);
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      RegExp(r'\s').hasMatch(value)) {
    throw const FormatException('Invalid public photo URL');
  }
  return uri;
}
