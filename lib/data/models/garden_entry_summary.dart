/// The small subset of a saved garden entry needed for the first read check.
class GardenEntrySummary {
  const GardenEntrySummary({
    required this.id,
    required this.plantId,
    this.nickname,
  });

  final String id;
  final String plantId;
  final String? nickname;

  factory GardenEntrySummary.fromJson(Map<String, dynamic> json) {
    final id = json['garden_entry_id'];
    final plantId = json['plant_id'];
    final nickname = json['nickname'];
    if (id is! String ||
        id.isEmpty ||
        plantId is! String ||
        plantId.isEmpty ||
        (nickname != null && nickname is! String)) {
      throw const FormatException('Invalid garden entry');
    }
    return GardenEntrySummary(
      id: id,
      plantId: plantId,
      nickname: nickname as String?,
    );
  }
}
