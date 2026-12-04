import 'package:flutter/material.dart';

import '../../application/review_state.dart';

/// The quiz is optional: "¿Te animas al quiz?" before the figures.
///
/// The web shows it as a dialog; on the phone it takes the screen, so it can't
/// be skipped by tapping outside by accident.
class QuizOfferView extends StatelessWidget {
  const QuizOfferView({
    super.key,
    required this.stage,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  final ReviewQuizOffer stage;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final left = stage.quizMax - stage.answeredCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.quiz_outlined, size: 48, color: theme.colorScheme.primary),
        const SizedBox(height: 16),
        Text(
          '¿Te animas al quiz?',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          stage.answeredCount == 0
              ? 'Hasta ${stage.quizMax} preguntas rápidas para calentar antes '
                    'de las figuras. Es opcional.'
              : 'Te quedan hasta $left preguntas. Es opcional.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: busy ? null : onAccept,
          child: const Text('Sí, me animo'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: busy ? null : onDecline,
          child: Text(busy ? 'Cargando…' : 'No, a la acción'),
        ),
      ],
    );
  }
}
