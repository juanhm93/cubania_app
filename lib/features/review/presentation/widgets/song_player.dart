import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../domain/review_song.dart';

/// The list of songs with a player inside the app: one song plays at a time.
///
/// The audio URL is signed and expires, so it is asked for with [loadUrl] when
/// the student presses play, and asked for again once it is about to expire.
class SongPlayer extends StatefulWidget {
  const SongPlayer({
    super.key,
    required this.songs,
    required this.loadUrl,
    this.onDownload,
  });

  final List<ReviewSong> songs;

  /// A signed URL to stream the song.
  final Future<ReviewSongAudioUrl> Function(int songId) loadUrl;

  /// Saves the song on the phone; no download button without it.
  final ValueChanged<ReviewSong>? onDownload;

  @override
  State<SongPlayer> createState() => _SongPlayerState();
}

class _SongPlayerState extends State<SongPlayer> {
  /// Created on the first play, so just listing the songs needs no plugin.
  AudioPlayer? _player;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  int? _currentSongId;
  ReviewSongAudioUrl? _currentUrl;

  /// The song whose URL is being fetched; a newer tap replaces it.
  int? _loadingSongId;

  AudioPlayer get _audio {
    final existing = _player;
    if (existing != null) return existing;

    final player = AudioPlayer();
    _subscriptions
      ..add(player.playerStateStream.listen((_) => _refresh()))
      ..add(
        player.playbackEventStream.listen(
          null,
          onError: (Object _, StackTrace _) => _failed(),
        ),
      );

    return _player = player;
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _player?.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _failed() {
    if (!mounted) return;

    // Forget the URL: the next play asks for a fresh one.
    setState(() {
      _loadingSongId = null;
      _currentSongId = null;
      _currentUrl = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No pudimos reproducir la canción.')),
    );
  }

  bool get _isPlaying {
    final player = _player;

    return player != null &&
        player.playing &&
        player.processingState != ProcessingState.completed;
  }

  Future<void> _toggle(ReviewSong song) async {
    final player = _audio;
    final isCurrent = song.id == _currentSongId;

    if (isCurrent && _isPlaying) {
      await player.pause();
      return;
    }

    final url = _currentUrl;
    if (isCurrent && url != null && !url.expiresSoon()) {
      if (player.processingState == ProcessingState.completed) {
        await player.seek(Duration.zero);
      }
      // play() only completes when the song stops, so it is not awaited.
      unawaited(player.play());
      return;
    }

    await _load(song, from: isCurrent ? player.position : Duration.zero);
  }

  Future<void> _load(ReviewSong song, {required Duration from}) async {
    final player = _audio;
    setState(() => _loadingSongId = song.id);

    try {
      await player.pause();
      final audioUrl = await widget.loadUrl(song.id);
      if (!mounted || _loadingSongId != song.id) return;

      await player.setUrl(audioUrl.url, initialPosition: from);
      if (!mounted || _loadingSongId != song.id) return;

      setState(() {
        _loadingSongId = null;
        _currentSongId = song.id;
        _currentUrl = audioUrl;
      });
      unawaited(player.play());
    } catch (_) {
      // A newer tap interrupted this load: that one decides what to show.
      if (_loadingSongId == song.id) _failed();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final song in widget.songs)
          _SongCard(
            song: song,
            loading: song.id == _loadingSongId,
            playing: song.id == _currentSongId && _isPlaying,
            player: song.id == _currentSongId ? _player : null,
            onToggle: song.audio.available ? () => _toggle(song) : null,
            onDownload: song.audio.available && widget.onDownload != null
                ? () => widget.onDownload!(song)
                : null,
          ),
      ],
    );
  }
}

class _SongCard extends StatelessWidget {
  const _SongCard({
    required this.song,
    required this.loading,
    required this.playing,
    required this.player,
    required this.onToggle,
    required this.onDownload,
  });

  final ReviewSong song;
  final bool loading;
  final bool playing;

  /// Set only for the song loaded in the player, to show its progress.
  final AudioPlayer? player;
  final VoidCallback? onToggle;
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = song.audio.duration;
    final artist = song.artist;
    final player = this.player;

    return Card(
      color: theme.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            enabled: onToggle != null,
            leading: SizedBox.square(
              dimension: 40,
              child: loading
                  ? const Padding(
                      padding: EdgeInsets.all(8),
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : Icon(
                      playing
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_fill,
                      size: 40,
                      color: onToggle == null
                          ? theme.disabledColor
                          : theme.colorScheme.primary,
                      semanticLabel: playing ? 'Pausar' : 'Reproducir',
                    ),
            ),
            title: Text(song.title),
            subtitle: Text(
              [
                ?artist,
                if (!song.audio.available) 'Audio no disponible',
              ].join(' · '),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (duration != null) Text(formatDuration(duration)),
                if (onDownload != null)
                  IconButton(
                    onPressed: onDownload,
                    icon: const Icon(Icons.download_rounded),
                    tooltip: 'Descargar',
                  ),
              ],
            ),
            onTap: loading ? null : onToggle,
          ),
          if (player != null) _Progress(player: player, fallback: duration),
        ],
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.player, required this.fallback});

  final AudioPlayer player;
  final Duration? fallback;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: player.positionStream,
      builder: (context, snapshot) {
        final total = player.duration ?? fallback ?? Duration.zero;
        final position = snapshot.data ?? Duration.zero;
        final max = total.inMilliseconds.toDouble();
        final value = position.inMilliseconds.clamp(0, max).toDouble();

        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Slider(
                  value: value,
                  max: max > 0 ? max : 1,
                  onChanged: max > 0
                      ? (ms) => player.seek(Duration(milliseconds: ms.round()))
                      : null,
                ),
              ),
              Text(
                formatDuration(position),
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// `m:ss`, like 5:45.
String formatDuration(Duration duration) {
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

  return '$minutes:$seconds';
}
