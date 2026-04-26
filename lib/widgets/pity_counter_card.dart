import 'package:flutter/material.dart';
import '../models/pull_log_model.dart';
import '../models/banner_model.dart';

class PityCounterCard extends StatelessWidget {
  final BannerModel banner;
  final List<PullLogModel> logs;
  final VoidCallback? onReset;

  const PityCounterCard({
    super.key,
    required this.banner,
    required this.logs,
    this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate pity: sum pull_count since last 5-star
    int pityCount = 0;
    for (final log in logs) {
      if (log.bannerId == banner.id) {
        if (log.isFiveStar) break;
        pityCount += log.pullCount;
      }
    }

    final double progress = pityCount / banner.fiveStarPity;
    final Color progressColor = progress > 0.8
        ? const Color(0xFFF59E0B) // golden near pity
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
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 12,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Game badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C3AED).withOpacity(0.3),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    banner.game,
                    style: const TextStyle(
                        color: Color(0xFFA78BFA),
                        fontSize: 10,
                        fontWeight: FontWeight.w600),
                  ),
                ),
                const Spacer(),
                if (onReset != null)
                  GestureDetector(
                    onTap: onReset,
                    child: const Icon(Icons.refresh,
                        color: Colors.white38, size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              banner.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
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
                  ' / ${banner.fiveStarPity}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: progressColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${(progress * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                        color: progressColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Progress bar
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
            Text(
              pityCount == 0
                  ? '✨ Just reset — good luck!'
                  : progress > 0.8
                      ? '⚠️ Soft pity approaching! ${banner.fiveStarPity - pityCount} pulls left'
                      : '${banner.fiveStarPity - pityCount} pulls until guaranteed',
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
