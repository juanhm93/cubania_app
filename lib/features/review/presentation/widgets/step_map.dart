import 'package:flutter/material.dart';

import '../../application/review_state.dart';

/// The path of the session (quiz → figures → music → done) with the current
/// stop highlighted.
class StepMap extends StatelessWidget {
  const StepMap({super.key, required this.stage});

  static const List<({String label, IconData icon})> _steps = [
    (label: 'Quiz', icon: Icons.help_outline),
    (label: 'Figuras', icon: Icons.directions_walk),
    (label: 'Música', icon: Icons.music_note),
    (label: 'Listo', icon: Icons.emoji_events_outlined),
  ];

  final ReviewStage stage;

  /// Whether [stage] belongs to a session (and so shows the map).
  static bool showsFor(ReviewStage stage) => _indexOf(stage) != null;

  static int? _indexOf(ReviewStage stage) => switch (stage) {
    ReviewQuizOffer() || ReviewAnsweringQuiz() => 0,
    ReviewSelectingFigures() || ReviewWatchingFigures() => 1,
    ReviewListeningSongs() || ReviewExpired() => 2,
    ReviewCompleted() => 3,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final current = _indexOf(stage) ?? 0;

    return Row(
      children: [
        for (var index = 0; index < _steps.length; index++)
          Expanded(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: index <= current
                      ? colorScheme.primary
                      : colorScheme.surfaceContainerHighest,
                  foregroundColor: index <= current
                      ? colorScheme.onPrimary
                      : colorScheme.onSurfaceVariant,
                  child: Icon(
                    index < current ? Icons.check : _steps[index].icon,
                    size: 20,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _steps[index].label,
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: index == current
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: index <= current
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
