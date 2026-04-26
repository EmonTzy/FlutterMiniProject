import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/imported_pull.dart';
import '../../models/banner_model.dart';
import '../../models/pull_log_model.dart';
import '../../services/gacha_import_service.dart';
import '../../services/firestore_service.dart';

class ImportScreen extends StatefulWidget {
  final String uid;
  const ImportScreen({super.key, required this.uid});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen>
    with SingleTickerProviderStateMixin {
  final _urlController = TextEditingController();
  final _importService = GachaImportService();
  final _firestoreService = FirestoreService();

  _ImportState _state = _ImportState.idle;
  String _progressMessage = '';
  String? _errorMessage;

  List<ImportedPull> _fetchedPulls = [];
  List<GachaImportSummary> _summaries = [];

  bool _isSaving = false;
  bool _saveSuccess = false;

  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _urlController.dispose();
    _animController.dispose();
    super.dispose();
  }

  // ─── Actions ──────────────────────────────────────────────────────────────

  Future<void> _fetchPulls() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      setState(() => _errorMessage = 'Please paste your gacha history URL first.');
      return;
    }

    setState(() {
      _state = _ImportState.loading;
      _errorMessage = null;
      _progressMessage = 'Preparing…';
      _fetchedPulls = [];
      _summaries = [];
      _saveSuccess = false;
    });
    _animController.reset();

    try {
      final pulls = await _importService.fetchAllPulls(
        url,
        onProgress: (msg) {
          if (mounted) setState(() => _progressMessage = msg);
        },
        checkExists: (pullIds) => _firestoreService.checkPullsExist(widget.uid, pullIds),
      );

      if (pulls.isEmpty) {
        setState(() {
          _state = _ImportState.idle;
          _errorMessage = 'No new pulls found. You are already up to date, or the link has no records.';
        });
        return;
      }

      // Group into summaries by gacha type name
      final Map<String, List<ImportedPull>> grouped = {};
      for (final p in pulls) {
        grouped.putIfAbsent(p.gachaName, () => []).add(p);
      }
      final summaries = grouped.entries
          .map((e) => GachaImportSummary(gachaName: e.key, pulls: e.value))
          .toList();

      setState(() {
        _state = _ImportState.preview;
        _fetchedPulls = pulls;
        _summaries = summaries;
      });
      _animController.forward();
    } on GachaImportException catch (e) {
      setState(() {
        _state = _ImportState.idle;
        _errorMessage = e.message;
      });
    } catch (e) {
      setState(() {
        _state = _ImportState.idle;
        _errorMessage = 'Unexpected error: $e';
      });
    }
  }

  Future<void> _savePulls() async {
    setState(() => _isSaving = true);

    try {
      // Fetch existing banners to find a good match, or use a generic one
      final banners = await _firestoreService.getAllBanners();

      // Map gacha type names to rough banner matches
      BannerModel _findBanner(String gachaName, String gachaType) {
        // Try to find a matching banner by gacha type
        if (banners.isNotEmpty) {
          if (gachaType == '11' || gachaType == '1') {
            final hsr = banners.where(
                (b) => b.game.contains('Star Rail')).toList();
            if (hsr.isNotEmpty) return hsr.first;
          }
          return banners.first;
        }
        // Fallback — create a synthetic banner (won't exist in Firestore)
        return BannerModel(
          id: 'imported_$gachaType',
          name: gachaName,
          game: 'Honkai: Star Rail',
          fiveStarPity: 90,
        );
      }

      // Batch-write all pulls
      int saved = 0;
      for (final pull in _fetchedPulls) {
        final banner = _findBanner(pull.gachaName, pull.gachaType);
        final log = PullLogModel(
          id: '',
          bannerId: banner.id,
          bannerName: pull.gachaName,
          itemName: pull.name,
          gachaType: pull.gachaType,
          pullCount: 1,
          result: pull.starResult,
          isFiveStar: pull.isFiveStar,
          timestamp: pull.time,
        );
        await _firestoreService.importPullLog(widget.uid, pull.id, log);
        saved++;
      }

      if (mounted) {
        setState(() {
          _isSaving = false;
          _saveSuccess = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Save failed: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _reset() {
    setState(() {
      _state = _ImportState.idle;
      _errorMessage = null;
      _fetchedPulls = [];
      _summaries = [];
      _saveSuccess = false;
      _urlController.clear();
    });
    _animController.reset();
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white70, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Import Warp History',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildUrlSection(),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                _buildErrorBanner(_errorMessage!),
              ],
              if (_state == _ImportState.loading) ...[
                const SizedBox(height: 32),
                _buildLoadingSection(),
              ],
              if (_state == _ImportState.preview && !_saveSuccess) ...[
                const SizedBox(height: 24),
                FadeTransition(
                  opacity: _fadeAnim,
                  child: _buildPreviewSection(),
                ),
              ],
              if (_saveSuccess) ...[
                const SizedBox(height: 24),
                FadeTransition(
                  opacity: _fadeAnim,
                  child: _buildSuccessSection(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ─── Sections ─────────────────────────────────────────────────────────────

  Widget _buildUrlSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        // Header card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1E1042), Color(0xFF12102A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.download_for_offline_outlined,
                    color: Color(0xFFA78BFA), size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paste your gacha URL',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'HSR Global · All banner types · Up to 1000 pulls each',
                      style: TextStyle(
                        color: Color(0xFFA78BFA),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // URL input
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _errorMessage != null
                  ? Colors.redAccent.withOpacity(0.6)
                  : Colors.white.withOpacity(0.12),
            ),
          ),
          child: TextField(
            controller: _urlController,
            enabled: _state != _ImportState.loading,
            maxLines: 4,
            minLines: 3,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontFamily: 'monospace',
            ),
            decoration: InputDecoration(
              hintText:
                  'https://gs.hoyoverse.com/...?authkey=...\n\nor paste just the query string:\nauthkey=...&authkey_ver=1&...',
              hintStyle: TextStyle(
                color: Colors.white.withOpacity(0.2),
                fontSize: 11,
                fontFamily: 'monospace',
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(16),
              suffixIcon: _urlController.text.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(right: 4, bottom: 48),
                      child: IconButton(
                        icon: const Icon(Icons.clear_rounded,
                            color: Colors.white38, size: 18),
                        onPressed: () {
                          _urlController.clear();
                          setState(() => _errorMessage = null);
                        },
                      ),
                    )
                  : null,
            ),
            onChanged: (_) => setState(() => _errorMessage = null),
          ),
        ),
        const SizedBox(height: 8),
        // Paste from clipboard shortcut
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _state == _ImportState.loading
                ? null
                : () async {
                    final data = await Clipboard.getData('text/plain');
                    if (data?.text != null) {
                      _urlController.text = data!.text!;
                      setState(() => _errorMessage = null);
                    }
                  },
            icon: const Icon(Icons.content_paste_rounded,
                size: 14, color: Color(0xFFA78BFA)),
            label: const Text('Paste from clipboard',
                style: TextStyle(color: Color(0xFFA78BFA), fontSize: 12)),
            style: TextButton.styleFrom(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
          ),
        ),
        const SizedBox(height: 4),
        // Fetch button
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _state == _ImportState.loading ? null : _fetchPulls,
            icon: const Icon(Icons.sync_rounded, size: 18),
            label: const Text(
              'Fetch Pull History',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFF7C3AED).withOpacity(0.4),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingSection() {
    return Column(
      children: [
        const SizedBox(
          width: 48,
          height: 48,
          child: CircularProgressIndicator(
            color: Color(0xFF7C3AED),
            strokeWidth: 3,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          _progressMessage,
          style: const TextStyle(color: Colors.white70, fontSize: 14),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'This may take a moment for large histories…',
          style: TextStyle(
              color: Colors.white.withOpacity(0.3), fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.redAccent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.redAccent.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: Colors.redAccent, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewSection() {
    final total = _fetchedPulls.length;
    final fiveStars = _fetchedPulls.where((p) => p.isFiveStar).length;
    final fourStars = _fetchedPulls.where((p) => p.isFourStar).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Summary header
        const Text(
          'Fetch Complete',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        // Stats row
        Row(
          children: [
            _StatChip(
              label: 'Total',
              value: '$total',
              color: const Color(0xFF7C3AED),
            ),
            const SizedBox(width: 8),
            _StatChip(
              label: '5★',
              value: '$fiveStars',
              color: const Color(0xFFF59E0B),
            ),
            const SizedBox(width: 8),
            _StatChip(
              label: '4★',
              value: '$fourStars',
              color: const Color(0xFFA78BFA),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Per-banner breakdown
        ...(_summaries.map((s) => _BannerSummaryCard(summary: s))),
        const SizedBox(height: 20),

        // Warning note
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF59E0B).withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: const Color(0xFFF59E0B).withOpacity(0.25)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded,
                  color: Color(0xFFF59E0B), size: 16),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Each pull is saved as 1 individual log entry. Existing logs are not affected.',
                  style: TextStyle(color: Color(0xFFF59E0B), fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Save button
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _isSaving ? null : _savePulls,
            icon: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child:
                        CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.save_alt_rounded, size: 18),
            label: Text(
              _isSaving ? 'Saving…' : 'Save to Pity Tracker',
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              foregroundColor: Colors.white,
              disabledBackgroundColor:
                  const Color(0xFF059669).withOpacity(0.4),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: _isSaving ? null : _reset,
          child: const Text('Cancel & Start Over',
              style: TextStyle(color: Colors.white38, fontSize: 13)),
        ),
      ],
    );
  }

  Widget _buildSuccessSection() {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF059669).withOpacity(0.15),
            border: Border.all(
                color: const Color(0xFF059669).withOpacity(0.5), width: 2),
          ),
          child: const Icon(Icons.check_rounded,
              color: Color(0xFF34D399), size: 36),
        ),
        const SizedBox(height: 16),
        const Text(
          'Import Successful!',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${_fetchedPulls.length} pulls saved to your Pull Log.',
          style: const TextStyle(color: Colors.white60, fontSize: 14),
        ),
        const SizedBox(height: 32),
        SizedBox(
          height: 52,
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.history_rounded, size: 18),
            label: const Text('View Pull History',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: _reset,
          child: const Text('Import another URL',
              style: TextStyle(color: Color(0xFFA78BFA), fontSize: 13)),
        ),
      ],
    );
  }
}

// ─── State enum ───────────────────────────────────────────────────────────────

enum _ImportState { idle, loading, preview }

// ─── Helper Widgets ───────────────────────────────────────────────────────────

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color.withOpacity(0.7),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerSummaryCard extends StatelessWidget {
  final GachaImportSummary summary;

  const _BannerSummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFF7C3AED).withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.casino_outlined,
                color: Color(0xFFA78BFA), size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.gachaName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${summary.fiveStars}× 5★  ·  ${summary.fourStars}× 4★',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.45), fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF7C3AED).withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${summary.total} pulls',
              style: const TextStyle(
                color: Color(0xFFA78BFA),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
