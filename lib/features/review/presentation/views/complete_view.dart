import 'package:flutter/material.dart';

import '../../domain/review_today.dart';
import '../widgets/streak_card.dart';

/// Today's review is done and counted in the streak.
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
  final bool streakGrew;
  final bool busy;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '¡Buen trabajo, $firstName!',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Terminaste el repaso de hoy. Vuelve mañana para mantener la racha.',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        StreakCard(streak: streak, celebrate: streakGrew),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: busy ? null : onDone,
          child: const Text('Listo'),
        ),
      ],
    );
  }
}
