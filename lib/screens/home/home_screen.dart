import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../models/pull_log_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../pull_log/pull_log_screen.dart';
import '../achievement/achievement_wall_screen.dart';
import '../stamina/stamina_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  User get _user => _authService.currentUser!;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      _DashboardTab(user: _user, firestoreService: _firestoreService),
      PullLogScreen(uid: _user.uid),
      AchievementWallScreen(uid: _user.uid),
      StaminaScreen(),
    ];
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1035),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign Out', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to sign out?',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(color: Color(0xFFA78BFA))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed == true) await _authService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)],
                ),
              ),
              child:
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 10),
            const Text(
              'Pity Tracker',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: const Icon(Icons.logout_outlined,
                  color: Colors.white54, size: 20),
              onPressed: _signOut,
              tooltip: 'Sign Out',
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF12102A),
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.08)),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          backgroundColor: Colors.transparent,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFFA78BFA),
          unselectedItemColor: Colors.white38,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history_outlined),
              activeIcon: Icon(Icons.history),
              label: 'Pull Log',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.photo_library_outlined),
              activeIcon: Icon(Icons.photo_library),
              label: 'Wall',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bolt_outlined),
              activeIcon: Icon(Icons.bolt),
              label: 'Stamina',
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Dashboard Tab ─────────────────────────────────────────────────────────────

/// Defines one of the 4 HSR banner types shown on the dashboard.
class _HsrBannerDef {
  final String gachaType;
  final String name;
  final int pityThreshold;
  const _HsrBannerDef(this.gachaType, this.name, this.pityThreshold);
}

const _hsrBanners = [
  _HsrBannerDef('11', 'Character Event Warp', 90),
  _HsrBannerDef('12', 'Light Cone Event Warp', 80),
  _HsrBannerDef('1',  'Stellar Warp', 90),
];

class _DashboardTab extends StatelessWidget {
  final User user;
  final FirestoreService firestoreService;

  const _DashboardTab({
    required this.user,
    required this.firestoreService,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PullLogModel>>(
      stream: firestoreService.pullLogsStream(user.uid),
      builder: (context, logsSnap) {
        return StreamBuilder<Map<String, bool>>(
          stream: firestoreService.guaranteedStream(user.uid),
          builder: (context, guaranteedSnap) {
            final logs = logsSnap.data ?? [];
            final guaranteed = guaranteedSnap.data ?? {};

            final totalPulls =
                logs.fold<int>(0, (sum, l) => sum + l.pullCount);
            final totalFiveStars = logs.where((l) => l.isFiveStar).length;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header Card ──────────────────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7C3AED), Color(0xFF4338CA)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF7C3AED).withOpacity(0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, ${user.email?.split('@').first ?? 'Traveler'}! 👋',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Here\'s your gacha summary',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            _StatBadge(
                                label: 'Total Pulls', value: '$totalPulls'),
                            const SizedBox(width: 12),
                            _StatBadge(
                                label: '5★ Won', value: '$totalFiveStars'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Banner Type Pity Cards ─────────────────────────────
                  const Text(
                    'Pity Counters',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._hsrBanners.map((def) {
                    final isGuaranteed = guaranteed[def.gachaType] ?? false;
                    return _HsrPityCard(
                      def: def,
                      logs: logs,
                      isGuaranteed: isGuaranteed,
                      onToggleGuaranteed: () => firestoreService.setGuaranteed(
                        user.uid,
                        def.gachaType,
                        !isGuaranteed,
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ─── HSR Pity Card ────────────────────────────────────────────────────────────

/// One row in the 5★ history table.
class _FiveStarEntry {
  final String itemName;
  final int pityCount;
  final DateTime timestamp;
  _FiveStarEntry({required this.itemName, required this.pityCount, required this.timestamp});
}

/// Calculates the pity count at which each 5★ was pulled,
/// reading [bannerLogs] which are ordered newest-first.
List<_FiveStarEntry> _calcFiveStarHistory(List<PullLogModel> bannerLogs) {
  final chronological = bannerLogs.reversed.toList();
  final history = <_FiveStarEntry>[];
  int pity = 0;
  for (final log in chronological) {
    pity += log.pullCount;
    if (log.isFiveStar) {
      history.add(_FiveStarEntry(
        itemName: log.itemName?.isNotEmpty == true ? log.itemName! : '5★ Item',
        pityCount: pity,
        timestamp: log.timestamp,
      ));
      pity = 0;
    }
  }
  // Most recent first for display
  return history.reversed.toList();
}

class _HsrPityCard extends StatefulWidget {
  final _HsrBannerDef def;
  final List<PullLogModel> logs;
  final bool isGuaranteed;
  final VoidCallback onToggleGuaranteed;

  const _HsrPityCard({
    required this.def,
    required this.logs,
    required this.isGuaranteed,
    required this.onToggleGuaranteed,
  });

  @override
  State<_HsrPityCard> createState() => _HsrPityCardState();
}

class _HsrPityCardState extends State<_HsrPityCard> {
  bool _historyExpanded = false;

  @override
  Widget build(BuildContext context) {
    final bannerLogs = widget.logs
        .where((l) => l.gachaType == widget.def.gachaType)
        .toList();

    int pityCount = 0;
    for (final log in bannerLogs) {
      if (log.isFiveStar) break;
      pityCount += log.pullCount;
    }

    final lastFiveStar = bannerLogs.cast<PullLogModel?>().firstWhere(
          (l) => l!.isFiveStar,
          orElse: () => null,
        );

    final history = _calcFiveStarHistory(bannerLogs);

    final double progress = pityCount / widget.def.pityThreshold;
    final Color progressColor = progress > 0.8
        ? const Color(0xFFF59E0B)
        : progress > 0.5
            ? const Color(0xFF818CF8)
            : const Color(0xFF7C3AED);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.08),
            Colors.white.withOpacity(0.04),
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 12),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Title & guaranteed toggle ──────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.def.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: widget.onToggleGuaranteed,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: widget.isGuaranteed
                          ? const Color(0xFFF59E0B).withOpacity(0.2)
                          : Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: widget.isGuaranteed
                            ? const Color(0xFFF59E0B).withOpacity(0.5)
                            : Colors.white.withOpacity(0.15),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.isGuaranteed ? Icons.shield_rounded : Icons.shield_outlined,
                          size: 12,
                          color: widget.isGuaranteed ? const Color(0xFFF59E0B) : Colors.white38,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          widget.isGuaranteed ? 'Guaranteed' : 'No Guarantee',
                          style: TextStyle(
                            color: widget.isGuaranteed ? const Color(0xFFF59E0B) : Colors.white38,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ── Pity number ───────────────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$pityCount',
                  style: TextStyle(
                    color: progressColor,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                Text(
                  ' / ${widget.def.pityThreshold}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: progressColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${(progress * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                        color: progressColor, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // ── Progress bar ──────────────────────────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: Colors.white.withOpacity(0.1),
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
            const SizedBox(height: 8),

            // ── Status & last 5★ ──────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: Text(
                    pityCount == 0
                        ? '✨ Counter reset — good luck!'
                        : progress > 0.8
                            ? '⚠️ Approaching pity! ${widget.def.pityThreshold - pityCount} pulls left'
                            : '${widget.def.pityThreshold - pityCount} pulls until guaranteed 5★',
                    style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
                  ),
                ),
                if (lastFiveStar?.itemName != null)
                  Text(
                    'Last: ${lastFiveStar!.itemName}',
                    style: const TextStyle(
                      color: Color(0xFFF59E0B),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),

            // ── 5★ History expandable ────────────────────────────────────
            if (history.isNotEmpty) ...
              [
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => setState(() => _historyExpanded = !_historyExpanded),
                  child: Row(
                    children: [
                      const Icon(Icons.history_toggle_off_rounded,
                          color: Color(0xFFA78BFA), size: 14),
                      const SizedBox(width: 6),
                      Text(
                        '5★ History (${history.length})',
                        style: const TextStyle(
                          color: Color(0xFFA78BFA),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        _historyExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: const Color(0xFFA78BFA),
                        size: 18,
                      ),
                    ],
                  ),
                ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 250),
                  crossFadeState: _historyExpanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox.shrink(),
                  secondChild: _FiveStarHistoryTable(history: history),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final String label;
  final String value;

  const _StatBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.7), fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── 5★ History Table ──────────────────────────────────────────────────────────

class _FiveStarHistoryTable extends StatelessWidget {
  final List<_FiveStarEntry> history;
  const _FiveStarHistoryTable({required this.history});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          // Header row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                const Expanded(
                  flex: 4,
                  child: Text('Item',
                      style: TextStyle(
                          color: Colors.white38,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5)),
                ),
                const SizedBox(
                  width: 52,
                  child: Text('Pity',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.white38,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5)),
                ),
                const SizedBox(
                  width: 80,
                  child: Text('Date',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          color: Colors.white38,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5)),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white12),
          // Data rows
          ...history.asMap().entries.map((e) {
            final i = e.key;
            final entry = e.value;
            final isHigh = entry.pityCount >= 70;
            final Color pityColor = entry.pityCount >= 80
                ? const Color(0xFFEF4444)
                : entry.pityCount >= 60
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFF34D399);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Row(
                    children: [
                      // Star icon
                      const Text('★ ',
                          style: TextStyle(
                              color: Color(0xFFF59E0B), fontSize: 12)),
                      Expanded(
                        flex: 4,
                        child: Text(
                          entry.itemName,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // Pity count pill
                      SizedBox(
                        width: 52,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: pityColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${entry.pityCount}',
                              style: TextStyle(
                                  color: pityColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                      // Date
                      SizedBox(
                        width: 80,
                        child: Text(
                          DateFormat('dd MMM yy').format(entry.timestamp),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.35),
                              fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < history.length - 1)
                  const Divider(height: 1, color: Colors.white10),
              ],
            );
          }),
        ],
      ),
    );
  }
}
