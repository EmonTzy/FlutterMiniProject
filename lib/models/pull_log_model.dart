import 'package:cloud_firestore/cloud_firestore.dart';

class PullLogModel {
  final String id;
  final String bannerId;   // Reference to banners/{bannerId}
  final String bannerName; // Denormalized for quick display
  final String? itemName;  // Character/item name (from API import)
  final String? gachaType; // '1', '2', '11', '12' (HSR gacha type ID)
  final int pullCount;
  final String result;     // e.g. "4-star", "5-star", "3-star"
  final bool isFiveStar;
  final String? screenshotUrl;
  final DateTime timestamp;

  PullLogModel({
    required this.id,
    required this.bannerId,
    required this.bannerName,
    this.itemName,
    this.gachaType,
    required this.pullCount,
    required this.result,
    required this.isFiveStar,
    this.screenshotUrl,
    required this.timestamp,
  });

  factory PullLogModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PullLogModel(
      id: doc.id,
      bannerId: data['banner_id'] ?? '',
      bannerName: data['banner_name'] ?? '',
      itemName: data['item_name'],
      gachaType: data['gacha_type'],
      pullCount: data['pull_count'] ?? 1,
      result: data['result'] ?? '3-star',
      isFiveStar: data['is_five_star'] ?? false,
      screenshotUrl: data['screenshot_url'],
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'banner_id': bannerId,
      'banner_name': bannerName,
      if (itemName != null) 'item_name': itemName,
      if (gachaType != null) 'gacha_type': gachaType,
      'pull_count': pullCount,
      'result': result,
      'is_five_star': isFiveStar,
      'screenshot_url': screenshotUrl,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  PullLogModel copyWith({
    String? bannerId,
    String? bannerName,
    String? itemName,
    String? gachaType,
    int? pullCount,
    String? result,
    bool? isFiveStar,
    String? screenshotUrl,
  }) {
    return PullLogModel(
      id: id,
      bannerId: bannerId ?? this.bannerId,
      bannerName: bannerName ?? this.bannerName,
      itemName: itemName ?? this.itemName,
      gachaType: gachaType ?? this.gachaType,
      pullCount: pullCount ?? this.pullCount,
      result: result ?? this.result,
      isFiveStar: isFiveStar ?? this.isFiveStar,
      screenshotUrl: screenshotUrl ?? this.screenshotUrl,
      timestamp: timestamp,
    );
  }
}
