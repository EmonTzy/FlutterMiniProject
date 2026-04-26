/// A single pull record returned from the HoYoverse gacha log API.
class ImportedPull {
  final String id;         // Unique pull ID from the API
  final String name;       // Character/item name
  final String rankType;   // "3", "4", or "5"
  final String gachaType;  // "1","2","11","12"
  final String gachaName;  // Human-readable banner type
  final DateTime time;     // Pull timestamp

  ImportedPull({
    required this.id,
    required this.name,
    required this.rankType,
    required this.gachaType,
    required this.gachaName,
    required this.time,
  });

  factory ImportedPull.fromJson(Map<String, dynamic> json) {
    return ImportedPull(
      id: json['id'] as String,
      name: json['name'] as String,
      rankType: json['rank_type'] as String,
      gachaType: json['gacha_type'] as String,
      gachaName: json['gacha_type_name'] ?? _gachaLabel(json['gacha_type']),
      time: DateTime.parse(json['time'] as String),
    );
  }

  bool get isFiveStar => rankType == '5';
  bool get isFourStar => rankType == '4';

  String get starResult => switch (rankType) {
        '5' => '5-star',
        '4' => '4-star',
        _ => '3-star',
      };

  static String _gachaLabel(String? type) => switch (type) {
        '1' => 'Regular Warp',
        '2' => 'Departure Warp',
        '11' => 'Character Event Warp',
        '12' => 'Light Cone Event Warp',
        _ => 'Unknown Warp',
      };
}

/// Summary of an import job grouped by banner type.
class GachaImportSummary {
  final String gachaName;
  final List<ImportedPull> pulls;

  int get total => pulls.length;
  int get fiveStars => pulls.where((p) => p.isFiveStar).length;
  int get fourStars => pulls.where((p) => p.isFourStar).length;

  GachaImportSummary({required this.gachaName, required this.pulls});
}
