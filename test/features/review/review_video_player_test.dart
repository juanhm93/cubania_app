import 'package:cubania_app/core/network/api_exception.dart';
import 'package:cubania_app/core/theme/app_theme.dart';
import 'package:cubania_app/features/review/domain/review_session.dart';
import 'package:cubania_app/features/review/presentation/widgets/review_player/channel_player.dart';
import 'package:cubania_app/features/review/presentation/widgets/review_player/file_channel_player.dart';
import 'package:cubania_app/features/review/presentation/widgets/review_player/review_video_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A channel that only records what the player asks of it.
class FakeChannelPlayer extends ChannelPlayer {
  FakeChannelPlayer({
    this.status = ChannelStatus.idle,
    this.position = Duration.zero,
    this.duration = const Duration(minutes: 1),
    this.playbackRate = 1,
    this.muted = false,
  });

  @override
  ChannelStatus status;
  @override
  Duration position;
  @override
  Duration duration;
  @override
  double playbackRate;
  @override
  bool muted;
  @override
  bool get starting => false;
  @override
  bool get failed => false;

  int prepareCalls = 0;
  int playCalls = 0;
  int pauseCalls = 0;
  final List<Duration> seeks = [];

  @override
  Future<void> prepare() async => prepareCalls++;

  @override
  Future<void> play() async {
    playCalls++;
    status = ChannelStatus.playing;
    notifyListeners();
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    if (isActive) status = ChannelStatus.paused;
    notifyListeners();
  }

  @override
  Future<void> seekTo(Duration target) async {
    seeks.add(target);
    position = target;
    notifyListeners();
  }

  @override
  Future<void> setPlaybackRate(double rate) async {
    playbackRate = rate;
    notifyListeners();
  }

  @override
  Future<void> setMuted(bool value) async {
    muted = value;
    notifyListeners();
  }
}

void main() {
  /// Requests for the MP4's signed URL; every one fails, so no video plugin is
  /// needed.
  late int fileUrlRequests;

  Future<FigureVideoUrl> failingFileUrl() async {
    fileUrlRequests++;
    throw const ApiException(message: 'Sin conexión', statusCode: 503);
  }

  setUp(() => fileUrlRequests = 0);

  Future<void> pumpPlayer(WidgetTester tester, ReviewVideoPlayer player) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: Scaffold(body: SingleChildScrollView(child: player)),
      ),
    );
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pump();
  }

  testWidgets('with only YouTube there is no channel selector', (tester) async {
    final youtube = FakeChannelPlayer();

    await pumpPlayer(
      tester,
      ReviewVideoPlayer.withPlayers(
        title: 'Dile que no',
        youtube: youtube,
        thumbnailUrl: 'https://i.ytimg.com/vi/abc/hqdefault.jpg',
      ),
    );

    expect(find.text('Canal 1'), findsNothing);
    expect(find.text('Canal 2'), findsNothing);
    expect(find.byType(Image), findsOneWidget);
    expect(youtube.prepareCalls, 1);
  });

  testWidgets(
    'with only the MP4 it starts on Canal 2, asks for the URL at once and '
    'retries on tap after a failure',
    (tester) async {
      await pumpPlayer(
        tester,
        ReviewVideoPlayer.withPlayers(
          title: 'Sombrero',
          file: FileChannelPlayer(failingFileUrl),
        ),
      );
      await tester.pump();

      expect(fileUrlRequests, 1);
      expect(find.text('Canal 2'), findsNothing);
      expect(
        find.text('No se pudo cargar el video. Toca para reintentar'),
        findsOneWidget,
      );

      await tapText(tester, 'No se pudo cargar el video. Toca para reintentar');
      await tester.pump();

      expect(fileUrlRequests, 2);
    },
  );

  testWidgets(
    'with both it starts on Canal 1 and only asks for the MP4 on Canal 2',
    (tester) async {
      await pumpPlayer(
        tester,
        ReviewVideoPlayer.withPlayers(
          title: 'Dile que no',
          youtube: FakeChannelPlayer(),
          file: FileChannelPlayer(failingFileUrl),
        ),
      );
      await tester.pump();

      expect(find.text('Canal 1'), findsOneWidget);
      expect(fileUrlRequests, 0);

      await tapText(tester, 'Canal 2');
      await tester.pump();

      expect(fileUrlRequests, 1);
    },
  );

  testWidgets(
    'changing channel keeps the second, the speed and the mute, and keeps '
    'playing',
    (tester) async {
      final youtube = FakeChannelPlayer(
        status: ChannelStatus.playing,
        position: const Duration(seconds: 30),
        playbackRate: 1.25,
        muted: true,
      );
      final file = FakeChannelPlayer();

      await pumpPlayer(
        tester,
        ReviewVideoPlayer.withPlayers(
          title: 'Dile que no',
          youtube: youtube,
          file: file,
        ),
      );

      await tapText(tester, 'Canal 2');

      expect(youtube.pauseCalls, 1);
      expect(file.seeks, [const Duration(seconds: 30)]);
      expect(file.playbackRate, 1.25);
      expect(file.muted, isTrue);
      expect(file.playCalls, 1);
      expect(file.status, ChannelStatus.playing);
    },
  );

  testWidgets('a tap on the playing video pauses it', (tester) async {
    final youtube = FakeChannelPlayer(status: ChannelStatus.playing);

    await pumpPlayer(
      tester,
      ReviewVideoPlayer.withPlayers(title: 'Dile que no', youtube: youtube),
    );

    await tester.tapAt(tester.getCenter(find.byType(AspectRatio).first));
    await tester.pump();

    expect(youtube.pauseCalls, 1);
    expect(youtube.status, ChannelStatus.paused);
  });

  testWidgets('the speed and the mute go to the channel on screen', (
    tester,
  ) async {
    final youtube = FakeChannelPlayer();

    await pumpPlayer(
      tester,
      ReviewVideoPlayer.withPlayers(title: 'Dile que no', youtube: youtube),
    );

    await tapText(tester, '1.5×');
    await tester.tap(find.byTooltip('Silenciar'));
    await tester.pump();

    expect(youtube.playbackRate, 1.5);
    expect(youtube.muted, isTrue);
    expect(find.byTooltip('Activar sonido'), findsOneWidget);
  });
}
