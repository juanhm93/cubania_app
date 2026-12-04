import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/review_state.dart';

/// The path of the session (quiz → figures → music → done): finished steps
/// get a gold check, the current one is filled in gold.
class StepMap extends StatelessWidget {
  const StepMap({super.key, required this.stage});

  static const List<({String label, IconData icon})> _steps = [
    (label: 'Quiz', icon: Icons.help_outline_rounded),
    (label: 'Figuras', icon: Icons.directions_walk_rounded),
    (label: 'Música', icon: Icons.music_note_rounded),
    (label: 'Listo', icon: Icons.emoji_events_outlined),
  ];

  static const double _dot = 32;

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
    final current = _indexOf(stage) ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < _steps.length; index++)
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final done = index < current;
                  final isCurrent = index == current;

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // The line to the next step, from dot edge to dot edge.
                      if (index < _steps.length - 1)
                        Positioned(
                          top: _dot / 2 - 1,
                          left: width / 2 + _dot / 2 + 5,
                          width: width - _dot - 10,
                          child: Container(
                            height: 2,
                            decoration: BoxDecoration(
                              color: done
                                  ? CubaniaColors.gold
                                  : CubaniaColors.line,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      Align(
                        alignment: Alignment.topCenter,
                        child: Column(
                          children: [
                            _Dot(
                              icon: done
                                  ? Icons.check_rounded
                                  : _steps[index].icon,
                              done: done,
                              current: isCurrent,
                            ),
                            const SizedBox(height: 7),
                            Text(
                              _steps[index].label.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                                color: isCurrent
                                    ? CubaniaColors.text
                                    : done
                                    ? CubaniaColors.textMuted
                                    : CubaniaColors.textDim,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.icon, required this.done, required this.current});

  final IconData icon;
  final bool done;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final (background, border, foreground) = current
        ? (CubaniaColors.gold, CubaniaColors.gold, CubaniaColors.onGold)
        : done
        ? (
            CubaniaColors.goldSoft,
            CubaniaColors.gold.withValues(alpha: 0.7),
            CubaniaColors.gold,
          )
        : (CubaniaColors.ink, CubaniaColors.line, CubaniaColors.textDim);

    return Container(
      width: StepMap._dot,
      height: StepMap._dot,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: background,
        border: Border.all(color: border, width: 1.5),
        boxShadow: current
            ? [
                BoxShadow(
                  color: CubaniaColors.gold.withValues(alpha: 0.14),
                  spreadRadius: 5,
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 16, color: foreground),
    );
  }
}
