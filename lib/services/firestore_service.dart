import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/banner_model.dart';
import '../models/pull_log_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── Banners Collection ────────────────────────────────────────────────────

  CollectionReference get _banners => _db.collection('banners');

  /// Fetch all available banners
  Future<List<BannerModel>> getAllBanners() async {
    final snap = await _banners.get();
    return snap.docs.map((d) => BannerModel.fromFirestore(d)).toList();
  }

  /// Fetch a single banner by ID (relational reference)
  Future<BannerModel?> getBanner(String bannerId) async {
    final doc = await _banners.doc(bannerId).get();
    if (!doc.exists) return null;
    return BannerModel.fromFirestore(doc);
  }

  /// Seed default banners if none exist (called on first login)
  Future<void> seedDefaultBanners() async {
    final snap = await _banners.limit(1).get();
    if (snap.docs.isNotEmpty) return; // already seeded

    final defaults = [
      {'id': 'hsr_acheron_01', 'name': 'Acheron - On the Fall of an Aeon', 'game': 'Honkai: Star Rail', 'five_star_pity': 90},
      {'id': 'hsr_standard_01', 'name': 'Stellar Warp (Standard)', 'game': 'Honkai: Star Rail', 'five_star_pity': 90},
      {'id': 'gi_wanderer_01', 'name': 'Wanderer - Character Event Wish', 'game': 'Genshin Impact', 'five_star_pity': 90},
      {'id': 'gi_standard_01', 'name': 'Wanderlust Invocation (Standard)', 'game': 'Genshin Impact', 'five_star_pity': 90},
      {'id': 'zzz_standard_01', 'name': 'Stable Channel (Standard)', 'game': 'Zenless Zone Zero', 'five_star_pity': 90},
    ];

    final batch = _db.batch();
    for (final b in defaults) {
      batch.set(_banners.doc(b['id'] as String), {
        'name': b['name'],
        'game': b['game'],
        'five_star_pity': b['five_star_pity'],
      });
    }
    await batch.commit();
  }

  // ─── Pull Logs Sub-Collection ──────────────────────────────────────────────

  CollectionReference _pullLogs(String uid) =>
      _db.collection('users').doc(uid).collection('pull_logs');

  /// Real-time stream of pull logs, ordered by timestamp descending
  Stream<List<PullLogModel>> pullLogsStream(String uid) {
    return _pullLogs(uid)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => PullLogModel.fromFirestore(d)).toList());
  }

  /// Create: Add a new pull log (manual entry — auto-generated Firestore ID)
  Future<void> addPullLog(String uid, PullLogModel log) async {
    await _pullLogs(uid).add(log.toMap());
  }

  /// Import: Save a pull with the API's own ID as the Firestore document ID.
  /// Idempotent — calling this twice with the same [pullId] simply overwrites
  /// with the same data, so duplicate imports produce zero extra documents.
  Future<void> importPullLog(String uid, String pullId, PullLogModel log) async {
    await _pullLogs(uid).doc(pullId).set(log.toMap());
  }

  /// Update: Edit an existing pull log
  Future<void> updatePullLog(String uid, String logId, Map<String, dynamic> data) async {
    await _pullLogs(uid).doc(logId).update(data);
  }

  /// Delete: Remove a pull log
  Future<void> deletePullLog(String uid, String logId) async {
    await _pullLogs(uid).doc(logId).delete();
  }

  /// Delete all pull logs for a banner (reset pity)
  Future<void> resetPityForBanner(String uid, String bannerId) async {
    final snap = await _pullLogs(uid)
        .where('banner_id', isEqualTo: bannerId)
        .get();
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  /// Checks multiple pull IDs to see if they exist in Firestore.
  /// Returns a list of booleans corresponding to the input list.
  /// Uses chunked whereIn queries to minimize read operations.
  Future<List<bool>> checkPullsExist(String uid, List<String> pullIds) async {
    if (pullIds.isEmpty) return [];
    
    final existingIds = <String>{};
    
    // Firestore whereIn supports a maximum of 10 items
    for (var i = 0; i < pullIds.length; i += 10) {
      final chunk = pullIds.sublist(i, i + 10 > pullIds.length ? pullIds.length : i + 10);
      final snap = await _pullLogs(uid).where(FieldPath.documentId, whereIn: chunk).get();
      for (final doc in snap.docs) {
        existingIds.add(doc.id);
      }
    }
    
    return pullIds.map((id) => existingIds.contains(id)).toList();
  }

  // ─── User Document ─────────────────────────────────────────────────────────

  DocumentReference _userDoc(String uid) =>
      _db.collection('users').doc(uid);



  // ─── Guaranteed / 50-50 State ──────────────────────────────────────────────

  /// Stream of the guaranteed map: { gachaType: bool }
  /// e.g. { '11': true, '12': false }
  Stream<Map<String, bool>> guaranteedStream(String uid) {
    return _userDoc(uid).snapshots().map((snap) {
      if (!snap.exists) return {};
      final data = snap.data() as Map<String, dynamic>?;
      final raw = data?['guaranteed_map'] as Map<String, dynamic>? ?? {};
      return raw.map((k, v) => MapEntry(k, v == true));
    });
  }

  /// Toggle the guaranteed flag for a specific gacha type.
  Future<void> setGuaranteed(String uid, String gachaType, bool value) async {
    await _userDoc(uid).set({
      'guaranteed_map': {gachaType: value},
    }, SetOptions(merge: true));
  }
}
