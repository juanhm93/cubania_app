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
    expect(songs.single.url, 'https://open.spotify.com/track/abc');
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
