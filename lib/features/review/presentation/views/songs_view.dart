import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/review_song.dart';
import '../widgets/song_player.dart';

/// Songs of the student's level to practice at home, played inside the app.
/// The music has no clock: the student finishes whenever they want.
class SongsView extends StatelessWidget {
  const SongsView({
    super.key,
    required this.songs,
    required this.busy,
    required this.onLoadStreamUrl,
    required this.onLoadDownloadUrl,
    required this.onFinish,
  });

  final List<ReviewSong> songs;
  final bool busy;
  final Future<ReviewSongAudioUrl> Function(int songId) onLoadStreamUrl;
  final Future<ReviewSongAudioUrl> Function(int songId) onLoadDownloadUrl;
  final VoidCallback onFinish;

  /// Opens the signed download URL outside the app, which saves the file.
  Future<void> _download(BuildContext context, ReviewSong song) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      final audioUrl = await onLoadDownloadUrl(song.id);
      final opened = await launchUrl(
        Uri.parse(audioUrl.url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) throw StateError('Could not open ${audioUrl.url}');
    } on Object {
      messenger.showSnackBar(
        const SnackBar(content: Text('No pudimos descargar la canción.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Canciones para practicar',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Escucha las canciones de tu nivel y sigue el ritmo en casa.',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        if (songs.isEmpty)
          Text(
            'Aún no hay canciones configuradas para tu nivel.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        else
          SongPlayer(
            songs: songs,
            loadUrl: onLoadStreamUrl,
            onDownload: (song) => _download(context, song),
          ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: busy ? null : onFinish,
          child: Text(busy ? 'Guardando…' : 'Terminar repaso'),
        ),
      ],
    );
  }
}
