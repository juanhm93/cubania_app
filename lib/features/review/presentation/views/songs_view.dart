import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/cubania_ui.dart';
import '../../domain/review_song.dart';
import '../widgets/stage_layout.dart';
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
    return StageLayout(
      dock: ActionDock(
        children: [
          FilledButton(
            onPressed: busy ? null : onFinish,
            child: Text(busy ? 'Guardando…' : 'Terminar repaso'),
          ),
        ],
      ),
      children: [
        Text('Canciones para practicar', style: CubaniaText.display(36)),
        const SizedBox(height: 6),
        const Text(
          'Recomendadas para tu nivel. Descárgalas y sigue el ritmo en casa.',
          style: CubaniaText.muted,
        ),
        const SizedBox(height: 8),
        if (songs.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
              'Aún no hay canciones configuradas para tu nivel.',
              style: TextStyle(color: CubaniaColors.textDim),
            ),
          )
        else
          SongPlayer(
            songs: songs,
            loadUrl: onLoadStreamUrl,
            onDownload: (song) => _download(context, song),
          ),
      ],
    );
  }
}
