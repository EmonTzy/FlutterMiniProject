import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../models/achievement.dart';

class IsarService {
  late Future<Isar> db;

  IsarService() {
    db = openDB();
  }

  Future<Isar> openDB() async {
    if (Isar.instanceNames.isEmpty) {
      final dir = await getApplicationDocumentsDirectory();
      return await Isar.open(
        [AchievementSchema],
        directory: dir.path,
        inspector: true,
      );
    }
    return Future.value(Isar.getInstance());
  }

  /// Hashes the Firebase UID string to an integer safely.
  /// This ensures every profile id is an integer as requested by the architecture constraints.
  int fastHash(String string) {
    var hash = 0xcbf29ce484222325;
    var i = 0;
    while (i < string.length) {
      final codeUnit = string.codeUnitAt(i++);
      hash ^= codeUnit >> 8;
      hash *= 0x100000001b3;
      hash ^= codeUnit & 0xFF;
      hash *= 0x100000001b3;
    }
    return hash;
  }

  /// Listen to all achievements for a specific Firebase User.
  Stream<List<Achievement>> listenToAchievements(String uid) async* {
    final isar = await db;
    final int profileId = fastHash(uid);
    yield* isar.achievements
        .filter()
        .profileIdEqualTo(profileId)
        .sortByTimestampDesc()
        .watch(fireImmediately: true);
  }

  /// Save an achievement using Isar.
  Future<void> saveAchievement(Achievement newAchievement) async {
    final isar = await db;
    await isar.writeTxn(() async {
      await isar.achievements.put(newAchievement);
    });
  }

  /// Delete an achievement from Isar DB by ID.
  Future<void> deleteAchievement(int id) async {
    final isar = await db;
    await isar.writeTxn(() async {
      await isar.achievements.delete(id);
    });
  }
}
