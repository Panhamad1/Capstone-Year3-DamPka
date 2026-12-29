/// Fields available to the private garden list.
class GardenEntrySummary {
  const GardenEntrySummary({
    required this.id,
    required this.plantId,
    this.nickname,
    this.startDate,
    this.active,
    this.commonName,
    this.scientificName,
  });

  final String id;
  final String plantId;
  final String? nickname;
  final DateTime? startDate;
  final bool? active;
  final String? commonName,scientificName;
  String get displayName=>nickname?.trim().isNotEmpty==true?nickname!:commonName??plantId;

  factory GardenEntrySummary.fromJson(Map<String, dynamic> json) {
    final id = json['garden_entry_id'];
    final plantId = json['plant_id'];
    final nickname = json['nickname'];
    final date = json['start_date'];
    final startDate = date is String ? DateTime.tryParse(date) : null;
    final status = json['status'];
    final commonName=json['common_name'],scientificName=json['scientific_name'];
    if (id is! String ||
        id.isEmpty ||
        plantId is! String ||
        plantId.isEmpty ||
        (nickname != null && nickname is! String) ||
        (date != null &&
            (startDate == null ||
                startDate.toIso8601String().split('T').first != date)) ||
        (status != null && status != 'active' && status != 'stopped') ||
        [commonName,scientificName].any((v)=>v!=null&&(v is! String||v.trim().isEmpty||v.runes.length>500))) {
      throw const FormatException('Invalid garden entry');
    }
    return GardenEntrySummary(
      id: id,
      plantId: plantId,
      nickname: nickname as String?,
      startDate: startDate,
      active: status == null ? null : status == 'active',
      commonName:commonName as String?,scientificName:scientificName as String?,
    );
  }
}
