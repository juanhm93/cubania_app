import 'package:flutter/foundation.dart';

/// Where the figure's video comes from.
enum VideoChannel {
  /// "Canal 1": the figure's YouTube video. First by default.
  youtube,

  /// "Canal 2": the figure's own MP4 in the private bucket.
  file,
}

enum ChannelStatus { idle, buffering, playing, paused, ended }

/// Same contract for YouTube and for the bucket MP4, so the controls never
/// need to know which channel is on screen.
abstract class ChannelPlayer extends ChangeNotifier {
  /// Same speeds as the web panel.
  static const List<double> playbackRates = [1, 1.25, 1.5];
  static const Duration skip = Duration(seconds: 15);

  ChannelStatus get status;

  /// Play was asked for and the video has not started yet.
  bool get starting;

  /// The video could not be loaded; the next [play] tries again.
  bool get failed;

  Duration get position;
  Duration get duration;
  double get playbackRate;
  bool get muted;

  bool get isActive =>
      status == ChannelStatus.playing || status == ChannelStatus.buffering;

  bool get canSeek => status != ChannelStatus.idle && duration > Duration.zero;

  /// Loading what the channel needs before playing, if it loads on demand.
  bool get loading => false;

  /// Gets the channel ready to play (the MP4 asks for its URL here). Called
  /// when the channel goes on screen. Safe to call more than once.
  Future<void> prepare() async {}

  Future<void> play();
  Future<void> pause();
  Future<void> seekTo(Duration position);
  Future<void> setPlaybackRate(double rate);
  Future<void> setMuted(bool muted);

  Future<void> toggle() => isActive ? pause() : play();
  Future<void> seekBy(Duration delta) => seekTo(position + delta);
}
