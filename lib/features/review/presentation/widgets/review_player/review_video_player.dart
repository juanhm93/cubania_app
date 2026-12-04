import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../../core/theme/app_theme.dart';
import '../../../domain/review_session.dart';
import 'channel_player.dart';
import 'file_channel_player.dart';
import 'youtube_channel_player.dart';

/// The review's only video player. A figure can have two channels: YouTube
/// (Canal 1, first by default) and its own MP4 from the bucket (Canal 2). Both
/// share the same stage and controls. No YouTube interface is ever reachable
/// and the MP4 has no native controls: the player never offers a download.
///
/// [details] goes between the timeline and the speed and channel settings.
class ReviewVideoPlayer extends StatefulWidget {
  ReviewVideoPlayer({
    super.key,
    required this.title,
    String? youtubeVideoId,
    Future<FigureVideoUrl> Function()? loadFileUrl,
    this.details,
  }) : assert(youtubeVideoId != null || loadFileUrl != null),
       thumbnailUrl = youtubeVideoId == null
           ? null
           : 'https://i.ytimg.com/vi/$youtubeVideoId/hqdefault.jpg',
       _createYoutube = youtubeVideoId == null
           ? null
           : (() => YoutubeChannelPlayer(youtubeVideoId)),
       _createFile = loadFileUrl == null
           ? null
           : (() => FileChannelPlayer(loadFileUrl));

  /// With players made outside, so tests need no WebView nor video plugin.
  /// The widget disposes them.
  @visibleForTesting
  ReviewVideoPlayer.withPlayers({
    super.key,
    required this.title,
    ChannelPlayer? youtube,
    ChannelPlayer? file,
    this.thumbnailUrl,
    this.details,
  }) : assert(youtube != null || file != null),
       _createYoutube = youtube == null ? null : (() => youtube),
       _createFile = file == null ? null : (() => file);

  final String title;

  /// YouTube's picture of the video, for our own cover.
  final String? thumbnailUrl;
  final Widget? details;

  final ChannelPlayer Function()? _createYoutube;
  final ChannelPlayer Function()? _createFile;

  @override
  State<ReviewVideoPlayer> createState() => _ReviewVideoPlayerState();
}

class _ReviewVideoPlayerState extends State<ReviewVideoPlayer> {
  ChannelPlayer? _youtube;
  ChannelPlayer? _file;
  late VideoChannel _channel;
  bool _switching = false;

  /// Where the thumb is while the student drags it; the video only seeks
  /// when they let go.
  double? _dragMs;

  ChannelPlayer get _player =>
      _channel == VideoChannel.file ? _file! : _youtube!;

  bool get _hasBoth => _youtube != null && _file != null;

  @override
  void initState() {
    super.initState();
    _youtube = widget._createYoutube?.call();
    _file = widget._createFile?.call();

    _channel = _youtube != null ? VideoChannel.youtube : VideoChannel.file;
    // Only the channel on screen loads: with YouTube first, the bucket is
    // not asked for anything until the student picks Canal 2.
    _player.prepare();
  }

  @override
  void dispose() {
    _youtube?.dispose();
    _file?.dispose();
    super.dispose();
  }

  /// Hands playback to the other channel at the same second, speed and mute,
  /// so changing channel feels like the same player.
  Future<void> _selectChannel(VideoChannel next) async {
    if (next == _channel || _switching) return;
    _switching = true;

    final from = _player;
    final to = next == VideoChannel.file ? _file! : _youtube!;
    final wasActive = from.isActive || from.starting;
    final position = from.position;

    setState(() {
      _channel = next;
      _dragMs = null;
    });

    try {
      await from.pause();
      await to.setPlaybackRate(from.playbackRate);
      await to.setMuted(from.muted);
      await to.seekTo(position);
      if (wasActive) {
        await to.play();
      } else {
        await to.prepare();
      }
    } finally {
      _switching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([?_youtube, ?_file]),
      builder: (context, _) => Semantics(
        label: widget.title,
        container: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _stage(),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: _transport(),
            ),
            ?widget.details,
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: _settings(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stage() {
    final player = _player;
    final status = player.status;
    final showCover =
        player.failed ||
        status == ChannelStatus.idle ||
        status == ChannelStatus.ended;
    final youtube = _youtube;
    final file = _file;

    return ClipRect(
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Colors.black),

              // Canal 1: three times taller than the stage and moved up one
              // height. The video fits the width and stays in the middle, so
              // YouTube's title bar and pause suggestions fall in the
              // clipped-out area. It never receives touches.
              if (youtube is YoutubeChannelPlayer)
                Positioned(
                  top: -box.maxHeight,
                  left: 0,
                  width: box.maxWidth,
                  height: box.maxHeight * 3,
                  child: IgnorePointer(
                    child: WebViewWidget(
                      controller: youtube.controller.webViewController,
                    ),
                  ),
                ),

              // Canal 2: covers YouTube while it is on; YouTube stays paused
              // below, not destroyed.
              if (_channel == VideoChannel.file)
                ColoredBox(
                  color: Colors.black,
                  child: switch (file) {
                    FileChannelPlayer(:final controller?)
                        when controller.value.isInitialized =>
                      Center(
                        child: AspectRatio(
                          aspectRatio: controller.value.aspectRatio,
                          child: IgnorePointer(child: VideoPlayer(controller)),
                        ),
                      ),
                    _ => null,
                  },
                ),

              // While it plays, a tap anywhere pauses and nothing reaches
              // the video underneath.
              if (player.isActive)
                Semantics(
                  button: true,
                  label: 'Pausar',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: player.pause,
                  ),
                ),

              if (status == ChannelStatus.paused && !showCover)
                _BigButton(
                  icon: Icons.play_arrow_rounded,
                  label: 'Reproducir',
                  loading: player.starting,
                  onTap: player.starting ? null : player.play,
                  background: Colors.black38,
                ),

              if (showCover) _cover(player),

              if (player.isActive &&
                  (player.starting || status == ChannelStatus.buffering))
                IgnorePointer(
                  child: Center(
                    child: Semantics(
                      label: 'Cargando video…',
                      child: const CircularProgressIndicator(
                        color: CubaniaColors.gold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Before the first play, at the end and after a failure: our own picture
  /// and button instead of whatever the video would show there.
  Widget _cover(ChannelPlayer player) {
    final failed = player.failed;
    final ended = player.status == ChannelStatus.ended;
    final loading = player.starting || player.loading;
    final thumbnailUrl = widget.thumbnailUrl;
    final label = failed
        ? 'No se pudo cargar el video. Toca para reintentar'
        : ended
        ? 'Repetir'
        : 'Reproducir';

    return Stack(
      fit: StackFit.expand,
      children: [
        // On Canal 2 the first frame of the MP4 is the picture.
        if (_channel == VideoChannel.youtube && thumbnailUrl != null)
          Image.network(
            thumbnailUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(color: Colors.black),
          ),
        _BigButton(
          icon: failed || ended
              ? Icons.replay_rounded
              : Icons.play_arrow_rounded,
          label: label,
          showLabel: failed || ended,
          loading: loading && !failed,
          onTap: loading && !failed ? null : player.play,
          background: Colors.black26,
        ),
      ],
    );
  }

  Widget _transport() {
    final player = _player;
    final duration = player.duration;
    final maxMs = duration.inMilliseconds <= 0
        ? 1.0
        : duration.inMilliseconds.toDouble();
    final positionMs = (_dragMs ?? player.position.inMilliseconds.toDouble())
        .clamp(0.0, maxMs);
    final shown = Duration(milliseconds: positionMs.round());
    const timeStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: CubaniaColors.textMuted,
      fontFeatures: [FontFeature.tabularFigures()],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SizedBox(
              width: 40,
              child: Text(
                _format(shown),
                textAlign: TextAlign.right,
                style: timeStyle,
              ),
            ),
            Expanded(
              child: Semantics(
                label: 'Progreso del video',
                child: Slider(
                  value: positionMs,
                  max: maxMs,
                  activeColor: CubaniaColors.gold,
                  inactiveColor: CubaniaColors.surfaceHigh,
                  onChanged: player.canSeek
                      ? (ms) => setState(() => _dragMs = ms)
                      : null,
                  onChangeEnd: player.canSeek
                      ? (ms) {
                          setState(() => _dragMs = null);
                          player.seekTo(Duration(milliseconds: ms.round()));
                        }
                      : null,
                  semanticFormatterCallback: (_) =>
                      '${_format(shown)} de ${_format(duration)}',
                ),
              ),
            ),
            SizedBox(
              width: 40,
              child: Text(_format(duration), style: timeStyle),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Retroceder 15 segundos',
              iconSize: 30,
              onPressed: player.canSeek
                  ? () => player.seekBy(-ChannelPlayer.skip)
                  : null,
              icon: const _SkipIcon(forward: false),
            ),
            const SizedBox(width: 18),
            IconButton.filled(
              tooltip: player.status == ChannelStatus.ended
                  ? 'Repetir'
                  : player.isActive
                  ? 'Pausar'
                  : 'Reproducir',
              iconSize: 32,
              style: IconButton.styleFrom(
                backgroundColor: CubaniaColors.gold,
                foregroundColor: CubaniaColors.onGold,
                minimumSize: const Size(56, 56),
              ),
              onPressed: player.toggle,
              icon: Icon(
                player.status == ChannelStatus.ended
                    ? Icons.replay_rounded
                    : player.isActive
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
              ),
            ),
            const SizedBox(width: 18),
            IconButton(
              tooltip: 'Adelantar 15 segundos',
              iconSize: 30,
              onPressed: player.canSeek
                  ? () => player.seekBy(ChannelPlayer.skip)
                  : null,
              icon: const _SkipIcon(forward: true),
            ),
          ],
        ),
      ],
    );
  }

  Widget _settings() {
    final player = _player;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_hasBoth) ...[
              Semantics(
                label: 'Canal de video',
                container: true,
                child: Row(
                  children: [
                    const _SettingLabel('Canal'),
                    Expanded(
                      child: _Segmented<VideoChannel>(
                        values: VideoChannel.values,
                        selected: _channel,
                        label: (channel) => switch (channel) {
                          VideoChannel.youtube => 'Canal 1',
                          VideoChannel.file => 'Canal 2',
                        },
                        onSelected: _selectChannel,
                      ),
                    ),
                    // Lines up with the mute button below.
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                const _SettingLabel('Velocidad'),
                Expanded(
                  child: _Segmented<double>(
                    values: ChannelPlayer.playbackRates,
                    selected: player.playbackRate,
                    label: _formatRate,
                    onSelected: player.setPlaybackRate,
                  ),
                ),
                IconButton(
                  tooltip: player.muted ? 'Activar sonido' : 'Silenciar',
                  color: player.muted
                      ? CubaniaColors.gold
                      : CubaniaColors.textMuted,
                  onPressed: () => player.setMuted(!player.muted),
                  icon: Icon(
                    player.muted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatRate(double rate) =>
      '${rate == rate.roundToDouble() ? rate.toInt() : rate}×';

  static String _format(Duration value) {
    final minutes = value.inMinutes;
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

/// The round play button in the middle of the stage.
class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.loading = false,
    this.showLabel = false,
    this.background,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final bool showLabel;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: loading ? 'Cargando video…' : label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ColoredBox(
          color: background ?? Colors.transparent,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: CubaniaColors.gold,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: loading
                    ? const SizedBox.square(
                        dimension: 26,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: CubaniaColors.onGold,
                        ),
                      )
                    : Icon(icon, color: CubaniaColors.onGold, size: 40),
              ),
              if (showLabel && !loading) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(blurRadius: 6)],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A circular arrow with "15" inside: Material only has 5, 10 and 30.
class _SkipIcon extends StatelessWidget {
  const _SkipIcon({required this.forward});

  final bool forward;

  @override
  Widget build(BuildContext context) {
    final size = IconTheme.of(context).size ?? 24;
    final arrow = Icon(Icons.replay_rounded, size: size);

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (forward) Transform.flip(flipX: true, child: arrow) else arrow,
          Padding(
            padding: EdgeInsets.only(top: size * 0.1),
            child: Text(
              '15',
              style: TextStyle(
                fontSize: size * 0.3,
                fontWeight: FontWeight.w700,
                color: IconTheme.of(context).color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingLabel extends StatelessWidget {
  const _SettingLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 78,
      child: Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: CubaniaColors.textMuted,
          ),
        ),
      ),
    );
  }
}

/// The options side by side; the current one is raised, in gold.
class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: CubaniaColors.ink,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        border: Border.all(color: CubaniaColors.line),
      ),
      child: Row(
        children: [
          for (final value in values)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(value),
                  child: Container(
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == selected
                          ? CubaniaColors.surfaceHigh
                          : Colors.transparent,
                      borderRadius: const BorderRadius.all(Radius.circular(9)),
                      border: Border.all(
                        color: value == selected
                            ? const Color(0xFF3A3541)
                            : Colors.transparent,
                      ),
                    ),
                    child: Text(
                      label(value),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: value == selected
                            ? CubaniaColors.gold
                            : CubaniaColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
