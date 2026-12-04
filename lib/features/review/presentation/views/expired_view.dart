import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/cubania_ui.dart';
import '../widgets/stage_layout.dart';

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
    return StageLayout(
      dock: ActionDock(
        children: [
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
      ),
      children: [
        const SizedBox(height: 12),
        const Center(
          child: FeatureIcon(
            icon: Icons.timer_off_outlined,
            color: CubaniaColors.error,
            background: CubaniaColors.errorSoft,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '¡Se acabó el tiempo!',
          textAlign: TextAlign.center,
          style: CubaniaText.display(40),
        ),
        const SizedBox(height: 10),
        Text(
          hasSelectedFigures
              ? 'Aún puedes ver tus canciones y terminar el repaso para sumar '
                    'el día a tu racha.'
              : 'El tiempo terminó antes de elegir tus figuras. Vuelve mañana '
                    'para un nuevo repaso.',
          textAlign: TextAlign.center,
          style: CubaniaText.lead,
        ),
      ],
    );
  }
}
