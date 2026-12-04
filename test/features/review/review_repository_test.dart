import 'package:cubania_app/core/network/api_client.dart';
import 'package:cubania_app/core/network/api_exception.dart';
import 'package:cubania_app/core/storage/token_storage.dart';
import 'package:cubania_app/features/review/data/review_repository.dart';
import 'package:cubania_app/features/review/domain/review_quiz.dart';
import 'package:cubania_app/features/review/domain/review_session.dart';
import 'package:cubania_app/features/review/domain/review_today.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  late FakeHttpAdapter adapter;
  late ReviewRepository repository;

  void setUpWith(
    ({int status, Object? body}) Function(RequestOptions options) respond,
  ) {
    adapter = FakeHttpAdapter(respond);

    final dio = buildApiClient(
      tokenStorage: InMemoryTokenStorage('12|secret'),
      onUnauthorized: () {},
      baseUrl: 'https://api.test/api/v1',
    )..httpClientAdapter = adapter;

    repository = ReviewRepository(dio);
  }

  RequestOptions lastRequest() => adapter.requests.last;

  test('fetchToday reads the session in progress and the streak', () async {
    setUpWith(
      (_) => (
        status: 200,
        body: {
          'data': reviewTodayJson(
            status: 'in_progress',
            session: reviewSessionJson(
              nextStep: 'review_figures',
              selectedFigures: [sampleFigureJson, sampleEarlierFigureJson],
            ),
          ),
        },
      ),
    );

    final today = await repository.fetchToday();

    expect(lastRequest().method, 'GET');
    expect(lastRequest().path, '/review/today');
    expect(lastRequest().headers['Authorization'], 'Bearer 12|secret');
    expect(today.status, ReviewTodayStatus.inProgress);
    expect(today.level.reviewMinutes, 30);
    expect(today.session?.nextStep, ReviewNextStep.reviewFigures);
    expect(today.session?.remainingSeconds, 1500);
    expect(today.session?.selectedFigures.first.youtubeVideoId, 'dQw4w9WgXcQ');
    expect(today.session?.selectedFigures.last.levelName, 'Iniciación');
    expect(today.session?.selectedFigures.last.youtubeVideoId, isNull);
    expect(today.streak.currentStreak, 3);
    expect(today.streak.recentDays, hasLength(7));
    expect(today.streak.recentDays.last.completed, isFalse);
  });

  test('fetchToday reads an available day without session', () async {
    setUpWith((_) => (status: 200, body: {'data': reviewTodayJson()}));

    final today = await repository.fetchToday();

    expect(today.status, ReviewTodayStatus.available);
    expect(today.session, isNull);
  });

  test('startSession accepts a new session and a resumed one', () async {
    for (final status in [201, 200]) {
      setUpWith((_) => (status: status, body: {'data': reviewSessionJson()}));

      final session = await repository.startSession();

      expect(lastRequest().method, 'POST');
      expect(lastRequest().path, '/review/sessions');
      expect(session.id, 9);
      expect(session.nextStep, ReviewNextStep.selectFigures);
    }
  });

  test('startSession surfaces the daily limit with its locked flag', () async {
    setUpWith(
      (_) => (
        status: 409,
        body: {
          'message': 'Ya usaste tu repaso de hoy. Vuelve mañana.',
          'locked': true,
        },
      ),
    );

    await expectLater(
      repository.startSession(),
      throwsA(
        isA<ApiException>()
            .having((exception) => exception.statusCode, 'statusCode', 409)
            .having((exception) => exception.data['locked'], 'locked', true),
      ),
    );
  });

  test('selectFigures sends the chosen ids', () async {
    setUpWith(
      (_) => (
        status: 200,
        body: {
          'data': [sampleFigureJson, sampleEarlierFigureJson],
        },
      ),
    );

    final figures = await repository.selectFigures(9, [12, 31]);

    expect(lastRequest().path, '/review/sessions/9/figures');
    expect(lastRequest().data, {
      'level_content_ids': [12, 31],
    });
    expect(figures.map((figure) => figure.id), [12, 31]);
  });

  test('recordFigureView accepts an empty 204', () async {
    setUpWith((_) => (status: 204, body: null));

    await repository.recordFigureView(9, 12);

    expect(lastRequest().method, 'POST');
    expect(lastRequest().path, '/review/sessions/9/figures/12/view');
  });

  test('fetchNextQuestion reads the question, or null at the end', () async {
    setUpWith((_) => (status: 200, body: {'data': sampleQuizQuestionJson}));

    final question = await repository.fetchNextQuestion(9);

    expect(lastRequest().path, '/review/sessions/9/quiz/next');
    expect(question?.type, QuizQuestionType.figure);
    expect(question?.options, hasLength(3));

    setUpWith((_) => (status: 200, body: {'data': null}));

    expect(await repository.fetchNextQuestion(9), isNull);
  });

  test('answerQuestion sends the option and reads the result', () async {
    setUpWith(
      (_) => (
        status: 200,
        body: {
          'data': {
            'is_correct': false,
            'correct_option_id': 70,
            'answered_at': '2026-10-25T14:10:00+00:00',
            'answered_count': 2,
            'quiz_max': 5,
          },
        },
      ),
    );

    final result = await repository.answerQuestion(
      sessionId: 9,
      questionId: 7,
      optionId: 71,
    );

    expect(lastRequest().path, '/review/sessions/9/quiz/7/answer');
    expect(lastRequest().data, {'quiz_option_id': 71});
    expect(result.isCorrect, isFalse);
    expect(result.correctOptionId, 70);
    expect(result.answeredCount, 2);
  });

  test('fetchSongs reads the songs of the session', () async {
    setUpWith(
      (_) => (
        status: 200,
        body: {
          'data': [sampleSongJson],
        },
      ),
    );

    final songs = await repository.fetchSongs(9);

    expect(lastRequest().path, '/review/sessions/9/songs');
    expect(songs.single.artist, 'Celia Cruz');
    expect(songs.single.audio.available, isTrue);
    expect(songs.single.audio.format, 'mp3');
    expect(songs.single.audio.duration, const Duration(seconds: 345));
  });

  test('fetchSongs survives a song without audio info', () async {
    setUpWith(
      (_) => (
        status: 200,
        body: {
          'data': [
            {'id': 6, 'title': 'Sin audio', 'artist': 'Nadie'},
          ],
        },
      ),
    );

    final songs = await repository.fetchSongs(9);

    expect(songs.single.audio.available, isFalse);
    expect(songs.single.audio.duration, isNull);
  });

  test('fetchSession reads a session by id', () async {
    setUpWith(
      (_) => (
        status: 200,
        body: {
          'data': reviewSessionJson(
            nextStep: 'expired',
            expired: true,
            remainingSeconds: 0,
            figureOptionsCount: 3,
            figureSelectionCount: 1,
            figureOptionsByLevel: true,
            selectedFigures: [sampleFigureJson],
          ),
        },
      ),
    );

    final session = await repository.fetchSession(9);

    expect(lastRequest().method, 'GET');
    expect(lastRequest().path, '/review/sessions/9');
    expect(session.nextStep, ReviewNextStep.expired);
    expect(session.figureOptionsCount, 3);
    expect(session.figureSelectionCount, 1);
    expect(session.figureOptionsByLevel, isTrue);
    expect(session.selectedFigures, hasLength(1));
  });

  test('a session without the course settings uses the defaults', () async {
    final json = reviewSessionJson()
      ..remove('figure_options_count')
      ..remove('figure_selection_count')
      ..remove('figure_options_by_level');

    final session = ReviewSession.fromJson(json);

    expect(session.figureOptionsCount, 4);
    expect(session.figureSelectionCount, 2);
    expect(session.figureOptionsByLevel, isFalse);
  });

  test('fetchSongAudioUrl asks the library for a signed URL', () async {
    setUpWith((_) => (status: 200, body: {'data': sampleSongAudioUrlJson}));

    final audioUrl = await repository.fetchSongAudioUrl(5);

    expect(lastRequest().method, 'POST');
    expect(lastRequest().path, '/songs/5/audio-url');
    expect(lastRequest().data, {'purpose': 'stream'});
    expect(audioUrl.url, startsWith('https://r2.test/'));
    expect(audioUrl.expiresAt, DateTime.utc(2026, 10, 25, 15));
    expect(audioUrl.filename, 'la-vida-es-un-carnaval.mp3');

    await repository.fetchSongAudioUrl(5, purpose: SongAudioPurpose.download);

    expect(lastRequest().data, {'purpose': 'download'});
  });

  test(
    'fetchFigureVideoUrl asks for the MP4 of a figure of the session',
    () async {
      setUpWith((_) => (status: 200, body: {'data': sampleFigureVideoUrlJson}));

      final videoUrl = await repository.fetchFigureVideoUrl(9, 44);

      expect(lastRequest().method, 'POST');
      expect(lastRequest().path, '/review/sessions/9/figures/44/video-url');
      expect(videoUrl.url, startsWith('https://r2.test/'));
      expect(videoUrl.expiresAt, DateTime.utc(2026, 10, 25, 14, 30));
      expect(videoUrl.version, 3);
    },
  );

  test(
    'fetchFigureVideoUrl turns a figure without MP4 into an error',
    () async {
      setUpWith((_) => (status: 404, body: {'message': 'Not Found'}));

      expect(
        () => repository.fetchFigureVideoUrl(9, 12),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    },
  );

  test('a figure reads its MP4 block, and older answers without it', () {
    final withFile = ReviewFigure.fromJson(sampleFileOnlyFigureJson);
    final youtubeOnly = ReviewFigure.fromJson(sampleFigureJson);
    final none = ReviewFigure.fromJson(sampleEarlierFigureJson);

    expect(withFile.video.available, isTrue);
    expect(withFile.video.version, 3);
    expect(withFile.video.sizeBytes, 48211234);
    expect(withFile.video.durationSeconds, 74);
    expect(withFile.hasAnyVideo, isTrue);

    expect(youtubeOnly.video.available, isFalse);
    expect(youtubeOnly.hasAnyVideo, isTrue);

    expect(none.video.available, isFalse);
    expect(none.hasAnyVideo, isFalse);
  });

  test('fetchSongs accepts a song without artist', () async {
    setUpWith(
      (_) => (
        status: 200,
        body: {
          'data': [
            {...sampleSongJson, 'artist': null},
          ],
        },
      ),
    );

    final songs = await repository.fetchSongs(9);

    expect(songs.single.artist, isNull);
  });

  test('completeSession returns the session and the new streak', () async {
    setUpWith(
      (_) => (
        status: 200,
        body: {
          'data': {
            'session': reviewSessionJson(
              nextStep: 'completed',
              completedAt: '2026-10-25T14:20:00+00:00',
            ),
            'streak': reviewStreakJson(current: 4),
          },
        },
      ),
    );

    final completion = await repository.completeSession(9);

    expect(lastRequest().path, '/review/sessions/9/complete');
    expect(completion.session.nextStep, ReviewNextStep.completed);
    expect(completion.session.completedAt, isNotNull);
    expect(completion.streak.currentStreak, 4);
  });

  test('a timed step answers 410 once the time ran out', () async {
    setUpWith(
      (_) => (
        status: 410,
        body: {'message': 'Se acabó el tiempo de este repaso.'},
      ),
    );

    await expectLater(
      repository.fetchFigureOptions(9),
      throwsA(
        isA<ApiException>()
            .having((exception) => exception.isGone, 'isGone', isTrue)
            .having(
              (exception) => exception.message,
              'message',
              'Se acabó el tiempo de este repaso.',
            ),
      ),
    );
  });
}
