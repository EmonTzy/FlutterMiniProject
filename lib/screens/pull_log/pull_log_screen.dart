import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/pull_log_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/pull_log_tile.dart';
import 'import_screen.dart';

const int _kPageSize = 20;

// ─── Hardcoded banner definitions (no Firestore needed) ───────────────────────
class _WarpBanner {
  final String gachaType;
  final String name;
  const _WarpBanner(this.gachaType, this.name);
}

const _kWarpBanners = [
  _WarpBanner('11', 'Character Event Warp'),
  _WarpBanner('12', 'Light Cone Event Warp'),
  _WarpBanner('1',  'Stellar Warp'),
];

// ─── Pull Log Screen ──────────────────────────────────────────────────────────

class PullLogScreen extends StatefulWidget {
  final String uid;
  const PullLogScreen({super.key, required this.uid});

  @override
  State<PullLogScreen> createState() => _PullLogScreenState();
}

class _PullLogScreenState extends State<PullLogScreen> {
  final _service = FirestoreService();
  int _currentPage = 0;

  void _onLogsUpdated(int totalCount) {
    final maxPage = totalCount == 0 ? 0 : ((totalCount - 1) ~/ _kPageSize);
    if (_currentPage > maxPage) {
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => setState(() => _currentPage = maxPage));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openModal(context, null),
        backgroundColor: const Color(0xFF7C3AED),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Pull', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: StreamBuilder<List<PullLogModel>>(
        stream: _service.pullLogsStream(widget.uid),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF7C3AED)),
            );
          }

          final logs = snap.data ?? [];
          _onLogsUpdated(logs.length);

          final totalPages =
              logs.isEmpty ? 1 : ((logs.length - 1) ~/ _kPageSize) + 1;
          final startIndex = _currentPage * _kPageSize;
          final endIndex = (startIndex + _kPageSize).clamp(0, logs.length);
          final pageLogs = logs.sublist(startIndex, endIndex);

          return CustomScrollView(
            slivers: [
              // ── Header ──────────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    children: [
                      const Text(
                        'Pull History',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      // Import
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ImportScreen(uid: widget.uid),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF7C3AED).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFF7C3AED).withOpacity(0.4),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.download_for_offline_outlined,
                                  color: Color(0xFFA78BFA), size: 14),
                              SizedBox(width: 4),
                              Text('Import',
                                  style: TextStyle(
                                      color: Color(0xFFA78BFA), fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7C3AED).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${logs.length} entries',
                          style: const TextStyle(
                              color: Color(0xFFA78BFA), fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (logs.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.casino_outlined,
                            size: 64, color: Colors.white.withOpacity(0.15)),
                        const SizedBox(height: 16),
                        const Text('No pull logs yet',
                            style: TextStyle(
                                color: Colors.white38,
                                fontSize: 16,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text('Tap + to log your first pull',
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.25),
                                fontSize: 13)),
                      ],
                    ),
                  ),
                )
              else ...[
                // ── Log list ───────────────────────────────────────────────
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final log = pageLogs[index];
                        return PullLogTile(
                          log: log,
                          onEdit: () => _openModal(context, log),
                          onDelete: () =>
                              _service.deletePullLog(widget.uid, log.id),
                        );
                      },
                      childCount: pageLogs.length,
                    ),
                  ),
                ),

                // ── Pagination bar ─────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _PageButton(
                          icon: Icons.chevron_left_rounded,
                          enabled: _currentPage > 0,
                          onTap: () => setState(() => _currentPage--),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF7C3AED).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: const Color(0xFF7C3AED).withOpacity(0.3)),
                          ),
                          child: Text(
                            'Page ${_currentPage + 1} of $totalPages',
                            style: const TextStyle(
                              color: Color(0xFFA78BFA),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        _PageButton(
                          icon: Icons.chevron_right_rounded,
                          enabled: _currentPage < totalPages - 1,
                          onTap: () => setState(() => _currentPage++),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  void _openModal(BuildContext context, PullLogModel? existing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddEditPullModal(
        service: _service,
        uid: widget.uid,
        existing: existing,
      ),
    );
  }
}

// ─── Page Button ──────────────────────────────────────────────────────────────

class _PageButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _PageButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: enabled
              ? const Color(0xFF7C3AED).withOpacity(0.2)
              : Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: enabled
                ? const Color(0xFF7C3AED).withOpacity(0.4)
                : Colors.white.withOpacity(0.08),
          ),
        ),
        child: Icon(
          icon,
          color: enabled ? const Color(0xFFA78BFA) : Colors.white24,
          size: 20,
        ),
      ),
    );
  }
}

// ─── Add / Edit Pull Modal ─────────────────────────────────────────────────────

class _AddEditPullModal extends StatefulWidget {
  final FirestoreService service;
  final String uid;
  final PullLogModel? existing;

  const _AddEditPullModal({
    required this.service,
    required this.uid,
    this.existing,
  });

  @override
  State<_AddEditPullModal> createState() => _AddEditPullModalState();
}

class _AddEditPullModalState extends State<_AddEditPullModal> {
  final _formKey = GlobalKey<FormState>();
  final _pullCountController = TextEditingController();
  final _itemNameController = TextEditingController();

  // Selected from the hardcoded list — no async loading needed
  _WarpBanner? _selectedWarp;
  String _result = '3-star';
  bool _isFiveStar = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    if (widget.existing != null) {
      final e = widget.existing!;
      _pullCountController.text = e.pullCount.toString();
      _itemNameController.text = e.itemName ?? '';
      _result = e.result;
      _isFiveStar = e.isFiveStar;

      // Find matching warp by gachaType first, fall back to bannerName
      _selectedWarp = _kWarpBanners.cast<_WarpBanner?>().firstWhere(
            (w) =>
                w!.gachaType == e.gachaType || w.name == e.bannerName,
            orElse: () => _kWarpBanners.first,
          );
    } else {
      _pullCountController.text = '1';
      _selectedWarp = _kWarpBanners.first;
    }
  }

  @override
  void dispose() {
    _pullCountController.dispose();
    _itemNameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final pullCount = int.parse(_pullCountController.text.trim());
    final itemName = _itemNameController.text.trim().isEmpty
        ? null
        : _itemNameController.text.trim();

    try {
      if (widget.existing == null) {
        // ── CREATE ─────────────────────────────────────────────────────
        final log = PullLogModel(
          id: '',
          bannerId: _selectedWarp!.gachaType,
          bannerName: _selectedWarp!.name,
          gachaType: _selectedWarp!.gachaType,
          itemName: itemName,
          pullCount: pullCount,
          result: _result,
          isFiveStar: _isFiveStar,
          timestamp: DateTime.now(),
        );
        await widget.service.addPullLog(widget.uid, log);
      } else {
        // ── UPDATE — always updates the EXISTING document ───────────────
        await widget.service.updatePullLog(
          widget.uid,
          widget.existing!.id,
          {
            'banner_id': _selectedWarp!.gachaType,
            'banner_name': _selectedWarp!.name,
            'gacha_type': _selectedWarp!.gachaType,
            'item_name': itemName,
            'pull_count': pullCount,
            'result': _result,
            'is_five_star': _isFiveStar,
          },
        );
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF12102A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).viewInsets.bottom + 
        MediaQuery.of(context).padding.bottom + 
        24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isEdit ? 'Edit Pull Log' : 'Add Pull Log',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),

            // ── Banner picker (hardcoded, no async) ──────────────────────
            const Text('Banner',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 8),
            DropdownButtonFormField<_WarpBanner>(
              value: _selectedWarp,
              dropdownColor: const Color(0xFF1A1035),
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: _inputDeco('Select a banner'),
              items: _kWarpBanners
                  .map((w) => DropdownMenuItem(
                        value: w,
                        child: Text(w.name,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 13)),
                      ))
                  .toList(),
              onChanged: (w) => setState(() => _selectedWarp = w),
              validator: (v) => v == null ? 'Select a banner' : null,
            ),
            const SizedBox(height: 14),

            // ── Item name ────────────────────────────────────────────────
            const Text('Item / Character Name',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _itemNameController,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('e.g. Acheron, Firefly, Blade…'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 14),

            // ── Pull count ───────────────────────────────────────────────
            const Text('Number of Pulls',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _pullCountController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDeco('e.g. 10'),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Required';
                final n = int.tryParse(v);
                if (n == null || n < 1) return 'Must be ≥ 1';
                if (n > 500) return 'Must be ≤ 500';
                return null;
              },
            ),
            const SizedBox(height: 14),

            // ── Result picker ────────────────────────────────────────────
            const Text('Result',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 8),
            Row(
              children: ['3-star', '4-star', '5-star'].map((r) {
                final selected = _result == r;
                final Color c = r == '5-star'
                    ? const Color(0xFFF59E0B)
                    : r == '4-star'
                        ? const Color(0xFFA78BFA)
                        : Colors.white38;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _result = r;
                        _isFiveStar = r == '5-star';
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? c.withOpacity(0.2)
                              : Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? c.withOpacity(0.6)
                                : Colors.white.withOpacity(0.12),
                          ),
                        ),
                        child: Text(
                          r,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: selected ? c : Colors.white38,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // ── Submit ───────────────────────────────────────────────────
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C3AED),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : Text(
                        isEdit ? 'Save Changes' : 'Add Pull',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String hint) => InputDecoration(
        hintText: hint,
        hintStyle:
            TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 13),
        filled: true,
        fillColor: Colors.white.withOpacity(0.07),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.15)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF7C3AED), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        errorStyle: const TextStyle(color: Colors.redAccent),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      );
}
