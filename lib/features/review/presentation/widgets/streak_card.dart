import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/review_today.dart';

/// The flame with the current streak, and the last seven days below it.
class StreakCard extends StatelessWidget {
  const StreakCard({super.key, required this.streak});

  final ReviewStreak? streak;

  @override
  Widget build(BuildContext context) {
    final count = streak?.currentStreak ?? 0;
    final recentDays = streak?.recentDays ?? const <StreakDay>[];
    final active = count > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active
                        ? CubaniaColors.goldSoft
                        : CubaniaColors.surfaceHigh,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.local_fire_department_outlined,
                    size: 24,
                    color: active ? CubaniaColors.gold : CubaniaColors.textDim,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text('$count', style: CubaniaText.display(30)),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              count == 1 ? 'día seguido' : 'días seguidos',
                              style: CubaniaText.display(30),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        active
                            ? 'Una sesión al día la mantiene viva'
                            : 'Empieza hoy tu racha',
                        style: CubaniaText.rowSubtitle,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (recentDays.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 14),
              WeekStrip(days: recentDays),
            ],
          ],
        ),
      ),
    );
  }
}

/// The last days as circles: filled gold with a check when the review was
/// done, a dashed gold ring for today.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.days});

  /// Monday first, as `DateTime.weekday` counts.
  static const List<String> _weekdayLetters = [
    'L',
    'M',
    'X',
    'J',
    'V',
    'S',
    'D',
  ];

  final List<StreakDay> days;

  static bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final day in days)
          Expanded(
            child: Column(
              children: [
                _DayCircle(completed: day.completed, today: _isToday(day.date)),
                const SizedBox(height: 6),
                Text(
                  _weekdayLetters[day.date.weekday - 1],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _isToday(day.date)
                        ? CubaniaColors.gold
                        : CubaniaColors.textDim,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DayCircle extends StatelessWidget {
  const _DayCircle({required this.completed, required this.today});

  final bool completed;
  final bool today;

  @override
  Widget build(BuildContext context) {
    if (completed) {
      return Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: CubaniaColors.gold,
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.check_rounded,
          size: 14,
          color: CubaniaColors.onGold,
        ),
      );
    }

    return CustomPaint(
      size: const Size.square(22),
      painter: _RingPainter(dashed: today),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.dashed});

  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = dashed ? CubaniaColors.gold : const Color(0xFF3A3541);
    final rect = Offset.zero & size;
    final circle = rect.deflate(0.75);

    if (!dashed) {
      canvas.drawOval(circle, paint);
      return;
    }

    const dashes = 12;
    const sweep = 2 * 3.141592653589793 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(circle, i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => oldDelegate.dashed != dashed;
}
