import 'package:flutter/material.dart';

import '../../domain/review_session.dart';
import '../../domain/review_today.dart';
import '../widgets/streak_card.dart';

/// Today's review can start: what the session has, the streak, and the button
/// that starts the clock.
class ReviewHomeView extends StatelessWidget {
  const ReviewHomeView({
    super.key,
    required this.firstName,
    required this.level,
    required this.streak,
    required this.busy,
    required this.onStart,
  });

  final String firstName;
  final ReviewLevel? level;
  final ReviewStreak? streak;
  final bool busy;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final level = this.level;

    // The time and the number of figures depend on the course, and the API
    // only gives them once the session starts (`level.reviewDurationSeconds`
    // is the level's default). So the home names no numbers for them.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (level != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Chip(label: Text(level.name)),
          ),
        const SizedBox(height: 8),
        Text(
          '¡Hola, $firstName!',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'El reloj empieza cuando tocas «Empezar repaso». Una sesión al día '
          'mantiene viva tu racha.',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        const Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Feature(icon: Icons.schedule, label: 'Con reloj'),
            _Feature(icon: Icons.help_outline, label: 'Quiz opcional'),
            _Feature(icon: Icons.directions_walk, label: 'Figuras'),
            _Feature(icon: Icons.music_note, label: '3 canciones'),
          ],
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: busy ? null : onStart,
          child: Text(busy ? 'Preparando…' : 'Empezar repaso'),
        ),
        const SizedBox(height: 24),
        StreakCard(streak: streak),
      ],
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }
}
