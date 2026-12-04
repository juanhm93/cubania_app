import 'dart:async';

import 'package:video_player/video_player.dart';

import '../../../domain/review_session.dart';
import 'channel_player.dart';

/// "Canal 2": the figure's own MP4 from the bucket.
///
/// The signed URL is only asked for when [prepare] is called (the student is
/// on Canal 2): while they stay on YouTube the bucket is never touched. Plays
/// and seeks asked for before it is ready wait for it.
class FileChannelPlayer extends ChannelPlayer {
  FileChannelPlayer(this._loadUrl);

  final Future<FigureVideoUrl> Function() _loadUrl;

  VideoPlayerController? controller;
  Future<void>? _loading;

  ChannelStatus _status = ChannelStatus.idle;
  bool _starting = false;
  bool _failed = false;
  bool _disposed = false;
  Duration _position = Duration.zero;
  Duration? _pendingSeek;
  double _rate = 1;
  bool _muted = false;

  @override
  ChannelStatus get status => _status;
  @override
  bool get starting => _starting;
  @override
  bool get failed => _failed;
  @override
  Duration get position => _position;
  @override
  Duration get duration => controller?.value.duration ?? Duration.zero;
  @override
  double get playbackRate => _rate;
  @override
  bool get muted => _muted;

  /// Asking for the URL or loading the first frame.
  @override
  bool get loading => _loading != null && controller == null;

  /// Asks for the URL and loads the first frame. Safe to call more than once.
  @override
  Future<void> prepare() {
    final loading = _loading ??= _load();
    _notify();
    return loading;
  }

  Future<void> _load() async {
    VideoPlayerController? next;

    try {
      final signed = await _loadUrl();
      if (_disposed) return;

      // No headers: the signature is in the query string, and any extra
      // header (Authorization, Host) would make R2 reject it.
      next = VideoPlayerController.networkUrl(Uri.parse(signed.url));
      await next.initialize();
      if (_disposed) {
        await next.dispose();
        return;
      }

      await next.setPlaybackSpeed(_rate);
      await next.setVolume(_muted ? 0 : 1);

      final seek = _pendingSeek;
      _pendingSeek = null;
      if (seek != null && seek > Duration.zero) {
        await next.seekTo(seek);
        _position = seek;
        if (_status == ChannelStatus.idle) _status = ChannelStatus.paused;
      }

      next.addListener(_onTick);
      controller = next;
      _notify();
    } catch (_) {
      await next?.dispose();
      _fail();
    }
  }

  void _onTick() {
    final value = controller?.value;
    if (value == null) return;

    if (value.hasError) {
      _fail();
      return;
    }

    _position = value.position;

    if (value.isCompleted) {
      _status = ChannelStatus.ended;
      _starting = false;
    } else if (value.isPlaying) {
      _status = value.isBuffering
          ? ChannelStatus.buffering
          : ChannelStatus.playing;
      _starting = false;
    } else if (_status == ChannelStatus.playing ||
        _status == ChannelStatus.buffering) {
      _status = ChannelStatus.paused;
    }

    _notify();
  }

  /// A failure (usually an expired URL) leaves the cover with "Toca para
  /// reintentar"; the next play asks for a new URL and resumes at the same
  /// second.
  void _fail() {
    if (_disposed) return;

    _pendingSeek ??= _position;
    final current = controller;
    controller = null;
    current?.removeListener(_onTick);
    unawaited(current?.dispose());
    _loading = null;
    _failed = true;
    _starting = false;
    _status = ChannelStatus.idle;
    _notify();
  }

  @override
  Future<void> play() async {
    _failed = false;
    _starting = true;
    _notify();

    await prepare();
    final current = controller;
    if (current == null || _disposed) return;

    if (_status == ChannelStatus.ended) await current.seekTo(Duration.zero);
    await current.play();
  }

  @override
  Future<void> pause() async {
    _starting = false;
    await controller?.pause();
    _notify();
  }

  @override
  Future<void> seekTo(Duration target) async {
    final current = controller;
    if (current == null) {
      _pendingSeek = target;
      return;
    }

    final max = current.value.duration - const Duration(milliseconds: 100);
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > max ? max : target);

    _position = clamped;
    if (_status == ChannelStatus.ended ||
        (_status == ChannelStatus.idle && clamped > Duration.zero)) {
      _status = ChannelStatus.paused;
    }
    _notify();

    await current.seekTo(clamped);
  }

  @override
  Future<void> setPlaybackRate(double rate) async {
    _rate = rate;
    _notify();
    await controller?.setPlaybackSpeed(rate);
  }

  @override
  Future<void> setMuted(bool muted) async {
    _muted = muted;
    _notify();
    await controller?.setVolume(muted ? 0 : 1);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    controller?.removeListener(_onTick);
    controller?.dispose();
    super.dispose();
  }
}
