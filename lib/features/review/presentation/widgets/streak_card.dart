import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/review_today.dart';

/// The flame with the current streak and the last seven days as dots.
class StreakCard extends StatelessWidget {
  const StreakCard({super.key, required this.streak, this.celebrate = false});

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

  final ReviewStreak? streak;

  /// Plays the "+1" when the streak just grew.
  final bool celebrate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = streak?.currentStreak ?? 0;
    final recentDays = streak?.recentDays ?? const <StreakDay>[];
    const onCard = Colors.white;

    final countText = Text(
      '$count',
      style: theme.textTheme.displayMedium?.copyWith(
        color: onCard,
        fontWeight: FontWeight.w800,
      ),
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(20)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [CubaniaColors.morado, CubaniaColors.moradoDeep],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.local_fire_department,
                  size: 48,
                  color: count > 0 ? CubaniaColors.fuego : CubaniaColors.lila,
                ),
                const SizedBox(width: 8),
                if (celebrate)
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.4, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: countText,
                  )
                else
                  countText,
                if (celebrate) ...[
                  const SizedBox(width: 8),
                  Text(
                    '+1',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: CubaniaColors.fuego,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
            Text(
              count == 0
                  ? 'Empieza hoy tu racha'
                  : count == 1
                  ? 'día seguido'
                  : 'días seguidos',
              style: theme.textTheme.titleMedium?.copyWith(color: onCard),
            ),
            if (recentDays.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Esta semana',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: CubaniaColors.lila,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final day in recentDays)
                    Column(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: day.completed
                                ? CubaniaColors.fuego
                                : Colors.transparent,
                            border: Border.all(
                              color: day.completed
                                  ? CubaniaColors.fuego
                                  : CubaniaColors.lila,
                              width: 2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _weekdayLetters[day.date.weekday - 1],
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: onCard,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
