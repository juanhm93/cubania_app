import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/cubania_ui.dart';
import '../../domain/review_session.dart';
import '../../domain/review_today.dart';
import '../widgets/stage_layout.dart';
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

  static const List<String> _weekdays = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  static const List<String> _months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  final String firstName;
  final ReviewLevel? level;
  final ReviewStreak? streak;
  final bool busy;
  final VoidCallback onStart;

  /// "Jueves 3 de diciembre".
  static String _today() {
    final now = DateTime.now();
    return '${_weekdays[now.weekday - 1]} ${now.day} de ${_months[now.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final level = this.level;

    // The time and the number of figures depend on the course, and the API
    // only gives them once the session starts (`level.reviewDurationSeconds`
    // is the level's default). So the home names no numbers for them.
    return StageLayout(
      children: [
        Text(
          _today().toUpperCase(),
          style: CubaniaText.eyebrow.copyWith(color: CubaniaColors.textDim),
        ),
        const SizedBox(height: 6),
        Text('¡Hola, $firstName!', style: CubaniaText.display(50)),
        if (level != null) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: LevelChip(label: level.name),
          ),
        ],
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tu repaso de hoy',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: CubaniaColors.textMuted,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.schedule_rounded,
                      size: 16,
                      color: CubaniaColors.gold,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Con reloj',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: CubaniaColors.gold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const _StepRow(
                  icon: Icons.help_outline_rounded,
                  title: 'Quiz opcional',
                  subtitle: 'Preguntas rápidas para calentar',
                  first: true,
                ),
                const _StepRow(
                  icon: Icons.directions_walk_rounded,
                  title: 'Figuras',
                  subtitle: 'De tu nivel o anteriores',
                ),
                const _StepRow(
                  icon: Icons.music_note_rounded,
                  title: '3 canciones',
                  subtitle: 'Para practicar en casa',
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: busy ? null : onStart,
                  child: Text(busy ? 'Preparando…' : 'Empezar repaso'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'El reloj empieza cuando tocas «Empezar repaso». Una sesión '
                  'al día mantiene viva tu racha.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: CubaniaColors.textDim),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        StreakCard(streak: streak),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.first = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: first
            ? null
            : const Border(top: BorderSide(color: CubaniaColors.line)),
      ),
      child: Row(
        children: [
          IconTile(icon: icon),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: CubaniaText.rowTitle),
                const SizedBox(height: 2),
                Text(subtitle, style: CubaniaText.rowSubtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
