import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/cubania_ui.dart';
import '../../domain/review_session.dart';
import '../widgets/review_player/review_video_player.dart';
import '../widgets/stage_layout.dart';

/// One of the chosen figures, with its video. The student can go back and
/// forth; leaving the last one for the music asks for confirmation, because
/// the figures can't be seen again today after that.
class FigureReviewView extends StatelessWidget {
  const FigureReviewView({
    super.key,
    required this.figure,
    required this.index,
    required this.total,
    this.upcoming = const [],
    required this.busy,
    required this.onPrevious,
    required this.onNext,
    required this.onGoToMusic,
    required this.onLoadVideoUrl,
  });

  final ReviewFigure figure;
  final int index;
  final int total;

  /// Names of the figures that come after this one.
  final List<String> upcoming;
  final bool busy;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onGoToMusic;

  /// A fresh signed URL for the figure's MP4 ("Canal 2"), asked for only when
  /// the student plays that channel.
  final Future<FigureVideoUrl> Function(int figureId) onLoadVideoUrl;

  bool get _isLast => index >= total - 1;

  Future<void> _confirmMusic(BuildContext context) async {
    // Closing the sheet another way means "Volver a los videos".
    final confirmed = await showConfirmSheet(
      context: context,
      icon: Icons.music_note_rounded,
      title: '¿Seguro que quieres continuar?',
      message: 'Después de la música no podrás volver a ver estas figuras hoy.',
      confirmLabel: 'Sí, ir a la música',
      cancelLabel: 'Volver a los videos',
    );

    if (confirmed == true) onGoToMusic();
  }

  @override
  Widget build(BuildContext context) {
    final levelName = figure.levelName;

    final details = Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(figure.name, style: CubaniaText.display(40)),
          const SizedBox(height: 4),
          Text(
            'Figura ${index + 1} de $total'
            '${levelName == null ? '' : ' · $levelName'}',
            style: CubaniaText.muted,
          ),
          if (figure.description != null) ...[
            const SizedBox(height: 10),
            Text(
              figure.description!,
              style: CubaniaText.lead.copyWith(color: CubaniaColors.text),
            ),
          ],
        ],
      ),
    );

    return StageLayout(
      padding: const EdgeInsets.only(bottom: 24),
      dock: ActionDock(
        children: [
          Row(
            children: [
              if (index > 0) ...[
                OutlinedButton(
                  onPressed: busy ? null : onPrevious,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(56, 56),
                    padding: EdgeInsets.zero,
                  ),
                  child: const Tooltip(
                    message: 'Figura anterior',
                    child: Icon(Icons.chevron_left_rounded, size: 26),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton(
                  onPressed: busy
                      ? null
                      : _isLast
                      ? () => _confirmMusic(context)
                      : onNext,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        busy
                            ? 'Cargando…'
                            : _isLast
                            ? 'Ir a la música'
                            : 'Siguiente figura',
                      ),
                      if (!busy) ...[
                        const SizedBox(width: 10),
                        const Icon(Icons.arrow_forward_rounded, size: 20),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 14),
          child: _FigureProgress(total: total, current: index),
        ),
        if (figure.hasAnyVideo)
          // A new player per figure: going back restarts the video.
          ReviewVideoPlayer(
            key: ValueKey(figure.id),
            title: figure.name,
            youtubeVideoId: figure.youtubeVideoId,
            loadFileUrl: figure.video.available
                ? () => onLoadVideoUrl(figure.id)
                : null,
            details: details,
          )
        else
          details,
        if (upcoming.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'SIGUIENTES',
                  style: CubaniaText.eyebrow.copyWith(
                    color: CubaniaColors.textDim,
                  ),
                ),
                const SizedBox(height: 10),
                _UpcomingFigures(names: upcoming, firstNumber: index + 2),
              ],
            ),
          ),
      ],
    );
  }
}

/// One segment per chosen figure; up to the current one are gold.
class _FigureProgress extends StatelessWidget {
  const _FigureProgress({required this.total, required this.current});

  final int total;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 0; index < total; index++) ...[
          if (index > 0) const SizedBox(width: 5),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: index <= current
                    ? CubaniaColors.gold
                    : CubaniaColors.surfaceHigh,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _UpcomingFigures extends StatelessWidget {
  const _UpcomingFigures({required this.names, required this.firstNumber});

  final List<String> names;
  final int firstNumber;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < 3; index++) ...[
            if (index > 0) const SizedBox(width: 8),
            Expanded(
              child: index < names.length
                  ? Container(
                      constraints: const BoxConstraints(minHeight: 64),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: CubaniaColors.surface,
                        borderRadius: CubaniaRadius.control,
                        border: Border.all(color: CubaniaColors.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${firstNumber + index}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: CubaniaColors.textDim,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            names[index],
                            style: CubaniaText.display(16).copyWith(height: 1),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }
}
