import 'package:isar/isar.dart';

part 'achievement.g.dart';

@collection
class Achievement {
  Id id = Isar.autoIncrement;

  /// To tie the image to a specific user.
  /// This will be the fast-hash of the user's Firebase UID.
  @Index()
  late int profileId;

  late String title;

  /// Just the filename (e.g., 'user_upload_123.png'), NOT the path.
  late String imageFilename;

  /// For sorting (newest first).
  late DateTime timestamp;
}
