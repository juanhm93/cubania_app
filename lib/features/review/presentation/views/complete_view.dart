import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/cubania_ui.dart';
import '../../domain/review_today.dart';
import '../widgets/stage_layout.dart';
import '../widgets/streak_card.dart';

/// Today's review is done and counted in the streak, which is the hero here.
class CompleteView extends StatelessWidget {
  const CompleteView({
    super.key,
    required this.firstName,
    required this.streak,
    required this.streakGrew,
    required this.busy,
    required this.onDone,
  });

  final String firstName;
  final ReviewStreak? streak;

  /// Plays the "+1" when the streak just grew.
  final bool streakGrew;
  final bool busy;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final count = streak?.currentStreak ?? 0;
    final recentDays = streak?.recentDays ?? const <StreakDay>[];

    final countText = Text(
      '$count',
      style: CubaniaText.display(
        84,
        color: CubaniaColors.gold,
      ).copyWith(height: 0.85),
    );

    return StageLayout(
      dock: ActionDock(
        children: [
          FilledButton(
            onPressed: busy ? null : onDone,
            child: const Text('Listo'),
          ),
        ],
      ),
      children: [
        Center(
          child: Container(
            width: 150,
            height: 150,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0x47F0C75E), Color(0x00F0C75E)],
                stops: [0, 0.68],
              ),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: CubaniaColors.gold,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.local_fire_department_outlined,
                size: 42,
                color: CubaniaColors.onGold,
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (streakGrew)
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
            if (streakGrew) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: const BoxDecoration(
                  color: CubaniaColors.goldSoft,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                child: const Text(
                  '+1',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: CubaniaColors.gold,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          count == 1 ? 'DÍA DE RACHA' : 'DÍAS DE RACHA',
          textAlign: TextAlign.center,
          style: CubaniaText.display(25).copyWith(letterSpacing: 3.5),
        ),
        const SizedBox(height: 14),
        Text(
          '¡Buen trabajo, $firstName!',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        const Text(
          'Terminaste el repaso de hoy. Vuelve mañana para mantener viva tu '
          'racha.',
          textAlign: TextAlign.center,
          style: CubaniaText.lead,
        ),
        if (recentDays.isNotEmpty) ...[
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: WeekStrip(days: recentDays),
            ),
          ),
        ],
      ],
    );
  }
}
