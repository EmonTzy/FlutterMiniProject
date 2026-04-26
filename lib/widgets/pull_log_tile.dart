import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/pull_log_model.dart';

class PullLogTile extends StatelessWidget {
  final PullLogModel log;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const PullLogTile({
    super.key,
    required this.log,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final Color starColor = log.isFiveStar
        ? const Color(0xFFF59E0B)
        : log.result == '4-star'
            ? const Color(0xFFA78BFA)
            : Colors.white38;

    final String starLabel = log.isFiveStar
        ? '★★★★★'
        : log.result == '4-star'
            ? '★★★★'
            : '★★★';

    return Dismissible(
      key: Key(log.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.3),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.redAccent),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF1A1035),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Delete Log',
                style: TextStyle(color: Colors.white)),
            content: const Text('Are you sure you want to delete this pull log?',
                style: TextStyle(color: Colors.white70)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel',
                    style: TextStyle(color: Color(0xFFA78BFA))),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Delete',
                    style: TextStyle(color: Colors.redAccent)),
              ),
            ],
          ),
        );
      },
      onDismissed: (_) => onDelete(),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white.withOpacity(0.05),
          border: Border.all(
            color: log.isFiveStar
                ? const Color(0xFFF59E0B).withOpacity(0.4)
                : Colors.white.withOpacity(0.1),
          ),
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: starColor.withOpacity(0.15),
              border: Border.all(color: starColor.withOpacity(0.5)),
            ),
            alignment: Alignment.center,
            child: Text(
              '${log.pullCount}',
              style: TextStyle(
                color: starColor,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
          title: Text(
            log.bannerName,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                starLabel,
                style: TextStyle(
                    color: starColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1),
              ),
              if (log.itemName != null && log.itemName!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  log.itemName!,
                  style: TextStyle(
                    color: starColor.withOpacity(0.85),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 2),
              Text(
                DateFormat('dd MMM yyyy, HH:mm').format(log.timestamp),
                style: TextStyle(
                    color: Colors.white.withOpacity(0.4), fontSize: 11),
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (log.isFiveStar)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    '5★',
                    style: TextStyle(
                      color: Color(0xFFF59E0B),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(Icons.edit_outlined,
                    color: Colors.white38, size: 18),
                onPressed: onEdit,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
