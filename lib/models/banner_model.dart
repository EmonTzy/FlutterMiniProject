import 'package:cloud_firestore/cloud_firestore.dart';

class BannerModel {
  final String id;
  final String name;
  final String game;
  final int fiveStarPity;

  BannerModel({
    required this.id,
    required this.name,
    required this.game,
    this.fiveStarPity = 90,
  });

  factory BannerModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BannerModel(
      id: doc.id,
      name: data['name'] ?? '',
      game: data['game'] ?? '',
      fiveStarPity: data['five_star_pity'] ?? 90,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'game': game,
      'five_star_pity': fiveStarPity,
    };
  }
}
