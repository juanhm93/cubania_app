import 'dart:async';

import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import 'channel_player.dart';

/// "Canal 1": the figure's YouTube video, driven through the iframe API with
/// YouTube's own interface turned off.
///
/// The package's `YoutubePlayer` widget is not used: on phones it paints the
/// WebView in an overlay above the whole screen, so it could not be clipped
/// nor covered by the review's own cover and controls. The stage shows
/// [controller]'s `webViewController` directly instead.
class YoutubeChannelPlayer extends ChannelPlayer {
  YoutubeChannelPlayer(this.videoId)
    : controller = YoutubePlayerController.fromVideoId(
        videoId: videoId,
        params: const YoutubePlayerParams(
          showControls: false,
          showFullscreenButton: false,
          showVideoAnnotations: false,
          strictRelatedVideos: true,
          enableKeyboard: false,
          enableCaption: false,
          playsInline: true,
          pointerEvents: PointerEvents.none,
          interfaceLanguage: 'es',
          captionLanguage: 'es',
        ),
      ) {
    _valueSub = controller.stream.listen(_onValue);
    _stateSub = controller.videoStateStream.listen(_onVideoState);
    controller.webViewController.setBackgroundColor(Colors.black);
    // What the package's widget would do on mount: load the iframe page.
    unawaited(controller.initWithParams(params: controller.params));
  }

  /// Stop this long before the real end so YouTube never paints its end
  /// screen with suggestions.
  static const Duration _endGuard = Duration(milliseconds: 400);

  final String videoId;
  final YoutubePlayerController controller;
  late final StreamSubscription<YoutubePlayerValue> _valueSub;
  late final StreamSubscription<YoutubeVideoState> _stateSub;

  ChannelStatus _status = ChannelStatus.idle;
  bool _starting = false;
  bool _started = false;
  bool _failed = false;
  bool _disposed = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  /// YouTube ignores seeks before the first play: they wait here.
  Duration? _pendingSeek;
  double _rate = 1;
  bool _muted = false;

  /// Our own cover while the video is stopped, instead of YouTube's.
  String get thumbnailUrl => 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg';

  @override
  ChannelStatus get status => _status;
  @override
  bool get starting => _starting;
  @override
  bool get failed => _failed;
  @override
  Duration get position => _position;
  @override
  Duration get duration => _duration;
  @override
  double get playbackRate => _rate;
  @override
  bool get muted => _muted;

  void _onValue(YoutubePlayerValue value) {
    final metaDuration = value.metaData.duration;
    if (metaDuration > Duration.zero) _duration = metaDuration;

    if (value.error != YoutubeError.none) {
      _failed = true;
      _starting = false;
      _status = ChannelStatus.idle;
      _notify();
      return;
    }

    final state = value.playerState;

    // The pause that _finish sends must not take us out of "ended".
    if (_status == ChannelStatus.ended && state != PlayerState.playing) return;

    if (state == PlayerState.ended) {
      unawaited(_finish());
      return;
    }

    if (state == PlayerState.playing && !_started) {
      _started = true;
      unawaited(_applyOnFirstPlay());
    }

    _status = switch (state) {
      PlayerState.playing => ChannelStatus.playing,
      PlayerState.buffering when _started => ChannelStatus.buffering,
      PlayerState.paused when _started => ChannelStatus.paused,
      _ => _status,
    };
    if (state == PlayerState.playing) {
      _starting = false;
      _failed = false;
    }

    _notify();
  }

  /// Speed, mute and a seek asked for before the video started only stick
  /// once YouTube is playing.
  Future<void> _applyOnFirstPlay() async {
    await controller.setPlaybackRate(_rate);
    _muted ? await controller.mute() : await controller.unMute();

    final seek = _pendingSeek;
    _pendingSeek = null;
    if (seek != null && seek > Duration.zero) await seekTo(seek);
  }

  void _onVideoState(YoutubeVideoState state) {
    if (_status == ChannelStatus.ended) return;

    _position = state.position;

    if (_status == ChannelStatus.playing &&
        _duration > Duration.zero &&
        _position >= _duration - _endGuard) {
      unawaited(_finish());
      return;
    }

    _notify();
  }

  /// Back to the start, paused, with our cover on top.
  Future<void> _finish() async {
    if (_status == ChannelStatus.ended) return;

    _status = ChannelStatus.ended;
    _starting = false;
    _position = Duration.zero;
    _notify();

    await controller.pauseVideo();
    await controller.seekTo(seconds: 0, allowSeekAhead: true);
  }

  @override
  Future<void> play() async {
    _starting = true;
    _failed = false;
    _notify();

    await controller.setPlaybackRate(_rate);
    await controller.playVideo();
  }

  @override
  Future<void> pause() async {
    _starting = false;
    _notify();
    await controller.pauseVideo();
  }

  @override
  Future<void> seekTo(Duration target) async {
    if (!_started) {
      _pendingSeek = target;
      return;
    }

    var clamped = target < Duration.zero ? Duration.zero : target;
    if (_duration > Duration.zero) {
      final max = _duration - _endGuard - const Duration(milliseconds: 100);
      if (clamped > max) clamped = max;
    }

    _position = clamped;
    if (_status == ChannelStatus.ended) _status = ChannelStatus.paused;
    _notify();

    await controller.seekTo(
      seconds: clamped.inMilliseconds / 1000,
      allowSeekAhead: true,
    );
  }

  @override
  Future<void> setPlaybackRate(double rate) async {
    _rate = rate;
    _notify();
    await controller.setPlaybackRate(rate);
  }

  @override
  Future<void> setMuted(bool muted) async {
    _muted = muted;
    _notify();
    muted ? await controller.mute() : await controller.unMute();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _valueSub.cancel();
    _stateSub.cancel();
    controller.close();
    super.dispose();
  }
}
