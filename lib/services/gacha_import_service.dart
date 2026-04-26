import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/imported_pull.dart';

/// Handles fetching gacha history from the HoYoverse API.
///
/// The source URL is a HoYoverse in-game link like:
///   https://gs.hoyoverse.com/hkrpg/event/.../index.html?authkey=...&authkey_ver=1&...
///
/// We extract only the required parameters and build a clean API URL,
/// preserving the original percent-encoding of the authkey to avoid
/// Dart's Uri class double-encoding the signature characters.
class GachaImportService {
  static const _baseApi =
      'https://public-operation-hkrpg-sg.hoyoverse.com/common/gacha_record/api/getGachaLog';

  // Only these params are forwarded from the source URL to the API.
  // We intentionally exclude noise like win_direction, gacha_id, os_system, etc.
  static const _requiredParams = [
    'authkey',
    'authkey_ver',
    'sign_type',
    'game_biz',
    'lang',
    'region',
  ];

  // All standard HSR gacha types
  static const _gachaTypes = ['1', '2', '11', '12'];

  /// Parses [rawUrl] for required query parameters and fetches all
  /// available gacha history for all banner types.
  ///
  /// Throws a [GachaImportException] on auth errors or invalid URLs.
  Future<List<ImportedPull>> fetchAllPulls(
    String rawUrl, {
    void Function(String message)? onProgress,
    Future<List<bool>> Function(List<String> pullIds)? checkExists,
  }) async {
    // Extract raw (still-encoded) param values from the source URL.
    // We do NOT use Uri.queryParameters which would decode them, because
    // re-encoding via Uri.replace() can corrupt the authkey signature.
    final extracted = _extractParams(rawUrl);
    final allPulls = <ImportedPull>[];

    for (final gachaType in _gachaTypes) {
      final label = switch (gachaType) {
        '1' => 'Regular Warp',
        '2' => 'Departure Warp',
        '11' => 'Character Event Warp',
        '12' => 'Light Cone Event Warp',
        _ => 'Unknown Warp',
      };
      onProgress?.call('Fetching $label…');
      final pulls = await _fetchBannerPulls(
        extracted, 
        gachaType, 
        onProgress: onProgress,
        checkExists: checkExists,
      );
      allPulls.addAll(pulls);
    }

    return allPulls;
  }

  // ─── URL parsing (preserves raw encoding) ─────────────────────────────────

  /// Returns an [_ExtractedParams] whose [rawSegments] map holds each
  /// parameter's value exactly as it appears in the URL — still
  /// percent-encoded — so we can splice it verbatim into the API URL.
  _ExtractedParams _extractParams(String rawUrl) {
    // Normalise: accept full URLs or bare query strings
    final queryString = rawUrl.contains('?')
        ? rawUrl.substring(rawUrl.indexOf('?') + 1)
        : rawUrl.trim();

    // Split into raw "key=rawValue" segments — no decoding of values
    final rawSegments = <String, String>{};
    for (final segment in queryString.split('&')) {
      final eq = segment.indexOf('=');
      if (eq < 0) continue;
      final key = Uri.decodeComponent(segment.substring(0, eq));
      final rawValue = segment.substring(eq + 1); // keep encoded!
      rawSegments[key] = rawValue;
    }

    // Validate that authkey is present
    if (!rawSegments.containsKey('authkey') ||
        rawSegments['authkey']!.isEmpty) {
      throw GachaImportException(
          'Could not find "authkey" in the URL. Make sure you pasted the full game link.');
    }

    return _ExtractedParams(rawSegments);
  }

  // ─── API fetching ──────────────────────────────────────────────────────────

  /// Fetch all pulls for a single [gachaType], auto-paginating until empty.
  Future<List<ImportedPull>> _fetchBannerPulls(
    _ExtractedParams params,
    String gachaType,
    {
      void Function(String message)? onProgress,
      Future<List<bool>> Function(List<String> pullIds)? checkExists,
    } 
  ) async {
    final pulls = <ImportedPull>[];
    String endId = '0';
    int retryCount = 0;

    while (true) {
      final segments = <String>[];

      for (final key in _requiredParams) {
        final rawVal = params.rawSegments[key];
        if (rawVal != null && rawVal.isNotEmpty) {
          segments.add('$key=$rawVal');
        }
      }

      segments.add('auth_appid=webview_gacha');
      segments.add('gacha_type=$gachaType');
      segments.add('size=20');
      segments.add('end_id=$endId');

      final uriString = '$_baseApi?${segments.join('&')}';
      final uri = Uri.parse(uriString);

      final response = await http.get(uri, headers: {
        'User-Agent': 'Mozilla/5.0',
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        throw GachaImportException(
            'Network error: HTTP ${response.statusCode}. Check your connection.');
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final retcode = json['retcode'] as int;

      // --- NEW: Handle Rate Limiting (-110) ---
      if (retcode == -110) {
        if (retryCount >= 3) {
          throw GachaImportException(
              'Server is continuously rate-limiting requests. Please try again later.');
        }
        retryCount++;
        onProgress?.call('Rate limit hit. Waiting to retry... ($retryCount/3)');
        
        // Wait 2 seconds and try the exact same endId again
        await Future.delayed(const Duration(seconds: 2));
        continue; 
      }

      // Reset retry count upon a successful response
      retryCount = 0;

      // -100 and -101 are true authkey expirations/corruptions
      if (retcode == -100 || retcode == -101) {
        throw GachaImportException(
            'Your link has expired (code $retcode). Please generate a new link from the game and try again.');
      }

      if (retcode != 0) {
        throw GachaImportException(
            'API error (code $retcode): ${json['message'] ?? 'Unknown error'}');
      }

      final data = json['data'] as Map<String, dynamic>?;
      final list = data?['list'] as List<dynamic>? ?? [];

      if (list.isEmpty) break; // No more pages

      bool reachedExisting = false;
      final pagePulls = list.map((item) => ImportedPull.fromJson(item as Map<String, dynamic>)).toList();

      if (checkExists != null) {
        final existsList = await checkExists(pagePulls.map((p) => p.id).toList());
        for (int i = 0; i < pagePulls.length; i++) {
          if (existsList[i]) {
            reachedExisting = true;
            break;
          }
          pulls.add(pagePulls[i]);
        }
      } else {
        pulls.addAll(pagePulls);
      }

      if (reachedExisting) break; // Stop pagination entirely

      // Set end_id to last fetched item's id for next page
      if (pulls.isNotEmpty) {
        endId = pulls.last.id;
      } else {
        break;
      }

      // Safety cap
      if (pulls.length >= 5000) break;

      // --- NEW: Polite Delay ---
      // Wait half a second before asking for the next page 
      // to prevent hitting -110 in the first place.
      await Future.delayed(const Duration(milliseconds: 500));
    }

    return pulls;
  }
}

// ─── Internal helper ──────────────────────────────────────────────────────────

/// Holds raw (still-percent-encoded) query parameter values extracted
/// directly from the source URL string, bypassing any Dart Uri decoding.
class _ExtractedParams {
  final Map<String, String> rawSegments;
  _ExtractedParams(this.rawSegments);
}

// ─── Public exception ─────────────────────────────────────────────────────────

/// Thrown when the HoYoverse API returns an error or the URL is invalid.
class GachaImportException implements Exception {
  final String message;
  GachaImportException(this.message);

  @override
  String toString() => message;
}
