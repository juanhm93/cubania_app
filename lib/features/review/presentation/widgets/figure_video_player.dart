import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../../../core/theme/app_theme.dart';

/// The figure's YouTube video, inside the app and the full width of the
/// screen, with speed buttons to follow the steps more slowly or more quickly.
///
/// [details] goes between the video and the speed buttons.
class FigureVideoPlayer extends StatefulWidget {
  const FigureVideoPlayer({super.key, required this.videoId, this.details});

  /// Same speeds as the web panel.
  static const List<double> playbackRates = [1, 1.25, 1.5];

  final String videoId;
  final Widget? details;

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
        ColoredBox(
          color: Colors.black,
          child: YoutubePlayer(controller: _controller),
        ),
        ?widget.details,
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: YoutubeValueBuilder(
                controller: _controller,
                buildWhen: (previous, current) =>
                    previous.playbackRate != current.playbackRate,
                builder: (context, value) => Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        'Velocidad',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: CubaniaColors.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SpeedSelector(
                        rates: FigureVideoPlayer.playbackRates,
                        selected: value.playbackRate,
                        label: _formatRate,
                        onSelected: _controller.setPlaybackRate,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The speeds side by side; the current one is raised, in gold.
class _SpeedSelector extends StatelessWidget {
  const _SpeedSelector({
    required this.rates,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<double> rates;
  final double selected;
  final String Function(double rate) label;
  final ValueChanged<double> onSelected;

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
          for (final rate in rates)
            Expanded(
              child: Semantics(
                button: true,
                selected: rate == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(rate),
                  child: Container(
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: rate == selected
                          ? CubaniaColors.surfaceHigh
                          : Colors.transparent,
                      borderRadius: const BorderRadius.all(Radius.circular(9)),
                      border: Border.all(
                        color: rate == selected
                            ? const Color(0xFF3A3541)
                            : Colors.transparent,
                      ),
                    ),
                    child: Text(
                      label(rate),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: rate == selected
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
