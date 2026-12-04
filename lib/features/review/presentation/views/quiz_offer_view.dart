import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/cubania_ui.dart';
import '../../application/review_state.dart';

/// The quiz is optional: "¿Te animas al quiz?" before the figures.
///
/// It looks like a bottom sheet, but it is a stage of the review: it can't be
/// skipped by tapping outside by accident.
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
    final left = stage.quizMax - stage.answeredCount;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: CubaniaColors.surface,
                  borderRadius: CubaniaRadius.sheet,
                  border: Border(top: BorderSide(color: CubaniaColors.line)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SheetHandle(),
                      const SizedBox(height: 22),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: FeatureIcon(icon: Icons.help_outline_rounded),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '¿Te animas al quiz?',
                        style: CubaniaText.display(36),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        stage.answeredCount == 0
                            ? 'Hasta ${stage.quizMax} preguntas rápidas para '
                                  'calentar. Si prefieres, pasamos directo a '
                                  'tus figuras.'
                            : 'Te quedan hasta $left preguntas. Es opcional.',
                        style: CubaniaText.lead,
                      ),
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed: busy ? null : onAccept,
                        child: const Text('Sí, me animo'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: busy ? null : onDecline,
                        child: Text(busy ? 'Cargando…' : 'No, a la acción'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
