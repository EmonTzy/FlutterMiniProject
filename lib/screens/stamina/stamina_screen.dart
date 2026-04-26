import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../services/notification_service.dart';

class StaminaScreen extends StatefulWidget {
  const StaminaScreen({super.key});

  @override
  State<StaminaScreen> createState() => _StaminaScreenState();
}

class _StaminaScreenState extends State<StaminaScreen> {
  final _notificationService = NotificationService();

  // HSR defaults: max 240, 6 min/point
  double _currentStamina = 120;
  double _maxStamina = 240;
  double _regenMinutes = 6;

  bool _reminderSet = false;
  String? _fillTimeDisplay;

  void _calculateFillTime() {
    final missing = _maxStamina - _currentStamina;
    final totalMinutes = (missing * _regenMinutes).round();
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;

    final fillTime = DateTime.now().add(Duration(minutes: totalMinutes));
    final timeStr = '${fillTime.hour.toString().padLeft(2, '0')}:${fillTime.minute.toString().padLeft(2, '0')}';

    setState(() {
      _fillTimeDisplay =
          '${hours}h ${mins}m (at $timeStr)';
    });
  }

  @override
  void initState() {
    super.initState();
    _calculateFillTime();
  }

  Future<void> _setReminder() async {
    final status = await Permission.notification.request();
    if (!status.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Notification permission is required'),
            backgroundColor: Colors.redAccent,
            action: SnackBarAction(
              label: 'Settings',
              textColor: Colors.white,
              onPressed: openAppSettings,
            ),
          ),
        );
      }
      return;
    }

    try {
      await _notificationService.scheduleStaminaNotification(
        currentStamina: _currentStamina.round(),
        maxStamina: _maxStamina.round(),
        regenMinutesPerPoint: _regenMinutes.round(),
      );
      setState(() => _reminderSet = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '⚡ Reminder set! You\'ll be notified when stamina is full.'),
            backgroundColor: const Color(0xFF7C3AED),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not set reminder: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _cancelReminder() async {
    await _notificationService.cancelStaminaNotification();
    setState(() => _reminderSet = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reminder cancelled'),
          backgroundColor: Colors.grey,
        ),
      );
    }
  }

  Future<void> _testNotification() async {
    await _notificationService.showTestNotification();
  }

  @override
  Widget build(BuildContext context) {
    final missing = _maxStamina - _currentStamina;
    final progress = _currentStamina / _maxStamina;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '⚡ Stamina Reminder',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Set a reminder for when your stamina is full',
            style: TextStyle(
                color: Colors.white.withOpacity(0.4), fontSize: 13),
          ),
          const SizedBox(height: 24),

          // ── Stamina Card ──────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1E3A5F), Color(0xFF0D1A33)],
              ),
              border: Border.all(color: Colors.blue.withOpacity(0.3)),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.15),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Current Stamina',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          fontWeight: FontWeight.w500),
                    ),
                    Text(
                      '${_currentStamina.round()} / ${_maxStamina.round()}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 10,
                    backgroundColor: Colors.white.withOpacity(0.1),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF38BDF8)),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  missing <= 0
                      ? '✅ Stamina is full!'
                      : 'Missing ${missing.round()} stamina',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.5), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Settings Card ─────────────────────────────────
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: Colors.white.withOpacity(0.05),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Settings',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16),
                ),
                const SizedBox(height: 20),

                // Current Stamina Slider
                _buildSlider(
                  label: 'Current Stamina',
                  value: _currentStamina,
                  min: 0,
                  max: _maxStamina,
                  color: const Color(0xFF38BDF8),
                  onChanged: (v) {
                    setState(() => _currentStamina = v);
                    _calculateFillTime();
                  },
                ),
                const SizedBox(height: 16),

                // Max Stamina Slider
                _buildSlider(
                  label: 'Max Stamina',
                  value: _maxStamina,
                  min: 60,
                  max: 400,
                  color: const Color(0xFF818CF8),
                  onChanged: (v) {
                    setState(() {
                      _maxStamina = v;
                      if (_currentStamina > _maxStamina) {
                        _currentStamina = _maxStamina;
                      }
                    });
                    _calculateFillTime();
                  },
                ),
                const SizedBox(height: 16),

                // Regen Rate Slider
                _buildSlider(
                  label: 'Regen Rate (min/point)',
                  value: _regenMinutes,
                  min: 1,
                  max: 12,
                  color: const Color(0xFF34D399),
                  divisions: 11,
                  onChanged: (v) {
                    setState(() => _regenMinutes = v);
                    _calculateFillTime();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Fill Time Card ────────────────────────────────
          if (_fillTimeDisplay != null && _currentStamina < _maxStamina)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: const Color(0xFF7C3AED).withOpacity(0.15),
                border: Border.all(
                    color: const Color(0xFF7C3AED).withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.timer_outlined,
                      color: Color(0xFFA78BFA), size: 20),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Stamina Full In',
                        style: TextStyle(
                            color: Colors.white54, fontSize: 11),
                      ),
                      Text(
                        _fillTimeDisplay!,
                        style: const TextStyle(
                          color: Color(0xFFA78BFA),
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),

          // ── Game Presets ──────────────────────────────────
          const Text(
            'Quick Presets',
            style: TextStyle(
                color: Colors.white54, fontSize: 13, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PresetChip(
                label: 'HSR (240)',
                onTap: () {
                  setState(() {
                    _maxStamina = 240;
                    _regenMinutes = 6;
                  });
                  _calculateFillTime();
                },
              ),
              _PresetChip(
                label: 'Genshin (200)',
                onTap: () {
                  setState(() {
                    _maxStamina = 200;
                    _regenMinutes = 8;
                  });
                  _calculateFillTime();
                },
              ),
              _PresetChip(
                label: 'ZZZ (240)',
                onTap: () {
                  setState(() {
                    _maxStamina = 240;
                    _regenMinutes = 6;
                  });
                  _calculateFillTime();
                },
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Buttons ───────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _currentStamina >= _maxStamina
                  ? null
                  : (_reminderSet ? _cancelReminder : _setReminder),
              style: ElevatedButton.styleFrom(
                backgroundColor: _reminderSet
                    ? Colors.grey.withOpacity(0.3)
                    : const Color(0xFF7C3AED),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              icon: Icon(
                  _reminderSet ? Icons.notifications_off : Icons.notifications_active,
                  size: 20),
              label: Text(
                _currentStamina >= _maxStamina
                    ? 'Stamina Already Full!'
                    : _reminderSet
                        ? 'Cancel Reminder'
                        : 'Set Stamina Reminder',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: _testNotification,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white54,
                side: BorderSide(color: Colors.white.withOpacity(0.15)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.notifications_outlined, size: 18),
              label: const Text('Test Notification',
                  style: TextStyle(fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required Color color,
    required ValueChanged<double> onChanged,
    int? divisions,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
            Text(
              value.round().toString(),
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: color,
            inactiveTrackColor: Colors.white.withOpacity(0.1),
            thumbColor: color,
            overlayColor: color.withOpacity(0.15),
            trackHeight: 4,
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PresetChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.07),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.15)),
        ),
        child: Text(
          label,
          style: const TextStyle(
              color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
