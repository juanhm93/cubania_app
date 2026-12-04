import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// The figure's YouTube video, inside the app, with speed buttons to follow
/// the steps more slowly or more quickly.
class FigureVideoPlayer extends StatefulWidget {
  const FigureVideoPlayer({super.key, required this.videoId});

  /// Same speeds as the web panel.
  static const List<double> playbackRates = [1, 1.25, 1.5];

  final String videoId;

  @override
  State<FigureVideoPlayer> createState() => _FigureVideoPlayerState();
}

class _FigureVideoPlayerState extends State<FigureVideoPlayer> {
  late final YoutubePlayerController _controller =
      YoutubePlayerController.fromVideoId(
        videoId: widget.videoId,
        params: const YoutubePlayerParams(
          showFullscreenButton: true,
          strictRelatedVideos: true,
          interfaceLanguage: 'es',
          captionLanguage: 'es',
        ),
      );

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  static String _formatRate(double rate) =>
      '${rate == rate.roundToDouble() ? rate.toInt() : rate}×';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          child: YoutubePlayer(controller: _controller),
        ),
        const SizedBox(height: 8),
        YoutubeValueBuilder(
          controller: _controller,
          buildWhen: (previous, current) =>
              previous.playbackRate != current.playbackRate,
          builder: (context, value) {
            return Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Velocidad',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                for (final rate in FigureVideoPlayer.playbackRates)
                  ChoiceChip(
                    label: Text(_formatRate(rate)),
                    selected: value.playbackRate == rate,
                    onSelected: (_) => _controller.setPlaybackRate(rate),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
