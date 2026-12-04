import 'package:flutter/material.dart';

import '../../domain/review_session.dart';
import '../widgets/figure_video_player.dart';

/// One of the chosen figures, with its video. The student can go back and
/// forth; leaving the last one for the music asks for confirmation, because
/// the figures can't be seen again today after that.
class FigureReviewView extends StatelessWidget {
  const FigureReviewView({
    super.key,
    required this.figure,
    required this.index,
    required this.total,
    required this.busy,
    required this.onPrevious,
    required this.onNext,
    required this.onGoToMusic,
  });

  final ReviewFigure figure;
  final int index;
  final int total;
  final bool busy;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onGoToMusic;

  bool get _isLast => index >= total - 1;

  Future<void> _confirmMusic(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      // Tapping outside or going back means "Volver a los videos".
      builder: (context) => AlertDialog(
        title: const Text('¿Seguro que quieres continuar?'),
        content: const Text(
          'Después de la música no podrás volver a ver estas figuras hoy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Volver a los videos'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sí, ir a la música'),
          ),
        ],
      ),
    );

    if (confirmed == true) onGoToMusic();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final videoId = figure.youtubeVideoId;
    final levelName = figure.levelName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Figura ${index + 1} de $total'
          '${levelName == null ? '' : ' · $levelName'}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          figure.name,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (figure.description != null) ...[
          const SizedBox(height: 8),
          Text(figure.description!, style: theme.textTheme.bodyLarge),
        ],
        if (videoId != null) ...[
          const SizedBox(height: 16),
          // A new player per figure: going back restarts the video.
          FigureVideoPlayer(key: ValueKey(figure.id), videoId: videoId),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: busy
              ? null
              : _isLast
              ? () => _confirmMusic(context)
              : onNext,
          child: Text(
            busy
                ? 'Cargando…'
                : _isLast
                ? 'Ir a la música'
                : 'Siguiente figura',
          ),
        ),
        if (index > 0) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: busy ? null : onPrevious,
            child: const Text('Figura anterior'),
          ),
        ],
      ],
    );
  }
}
