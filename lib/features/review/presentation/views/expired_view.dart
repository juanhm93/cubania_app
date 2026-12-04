import 'package:flutter/material.dart';

/// The time is a window, not a hard stop: if the student already chose their
/// figures they can still listen to the songs and finish to count the day.
class ExpiredView extends StatelessWidget {
  const ExpiredView({
    super.key,
    required this.hasSelectedFigures,
    required this.busy,
    required this.onShowSongs,
    required this.onDone,
  });

  final bool hasSelectedFigures;
  final bool busy;
  final VoidCallback onShowSongs;

  /// Back to the review's home, which then shows today as used.
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          Icons.timer_off_outlined,
          size: 48,
          color: theme.colorScheme.error,
        ),
        const SizedBox(height: 16),
        Text(
          '¡Se acabó el tiempo!',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          hasSelectedFigures
              ? 'Aún puedes ver tus canciones y terminar el repaso para sumar '
                    'el día a tu racha.'
              : 'El tiempo terminó antes de elegir tus figuras. Vuelve mañana '
                    'para un nuevo repaso.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        if (hasSelectedFigures)
          FilledButton(
            onPressed: busy ? null : onShowSongs,
            child: Text(busy ? 'Cargando…' : 'Ver canciones'),
          )
        else
          FilledButton(
            onPressed: busy ? null : onDone,
            child: const Text('Listo'),
          ),
      ],
    );
  }
}
