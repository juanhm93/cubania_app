import 'package:cubania_app/core/network/api_exception.dart';
import 'package:cubania_app/features/review/application/review_controller.dart';
import 'package:cubania_app/features/review/application/review_state.dart';
import 'package:cubania_app/features/review/domain/review_session.dart';
import 'package:cubania_app/features/review/domain/review_today.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  late FakeReviewRepository repository;

  ProviderContainer createContainer() {
    final container = ProviderContainer(
      overrides: [reviewRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    container.listen(reviewControllerProvider, (_, _) {});
    return container;
  }

  ReviewController controllerOf(ProviderContainer container) =>
      container.read(reviewControllerProvider.notifier);

  /// Lets the pending calls to the (fake) API finish.
  Future<ReviewState> settled(ProviderContainer container) async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
      final state = container.read(reviewControllerProvider);
      if (state.stage is! ReviewLoading && !state.busy) return state;
    }
    return container.read(reviewControllerProvider);
  }

  ReviewToday inProgressAt(String nextStep, {int answeredCount = 0}) {
    return ReviewToday.fromJson(
      reviewTodayJson(
        status: 'in_progress',
        session: reviewSessionJson(
          nextStep: nextStep,
          answeredCount: answeredCount,
          selectedFigures: [sampleFigureJson, sampleEarlierFigureJson],
        ),
      ),
    );
  }

  setUp(() {
    repository = FakeReviewRepository();
  });

  test('shows the home screen when today is available', () async {
    final container = createContainer();

    final state = await settled(container);

    expect(state.stage, isA<ReviewHome>());
    expect(state.level?.name, 'Básico 1');
    expect(state.streak?.currentStreak, 3);
  });

  test('shows the locked screen when today was already used', () async {
    repository.today = ReviewToday.fromJson(reviewTodayJson(status: 'locked'));
    final container = createContainer();

    expect((await settled(container)).stage, isA<ReviewLocked>());
  });

  test('shows the load error and retries', () async {
    repository.todayError = const ApiException(
      message: 'No tienes una inscripción activa en un curso de Cubanía.',
      statusCode: 404,
    );
    final container = createContainer();

    final failed = await settled(container);
    expect(failed.stage, isA<ReviewLoadFailed>());
    expect(
      (failed.stage as ReviewLoadFailed).message,
      startsWith('No tienes una inscripción activa'),
    );

    repository.todayError = null;
    await controllerOf(container).refresh();

    expect(container.read(reviewControllerProvider).stage, isA<ReviewHome>());
  });

  test('resumes a session in progress at the quiz', () async {
    repository.today = inProgressAt('quiz', answeredCount: 2);
    final container = createContainer();

    final state = await settled(container);

    final stage = state.stage as ReviewAnsweringQuiz;
    expect(stage.question.id, 7);
    expect(stage.answeredCount, 2);
    expect(stage.questionNumber, 3);
    expect(state.selectedFigures, hasLength(2));
  });

  test('resumes a session in progress at the figures and the songs', () async {
    repository.today = inProgressAt('review_figures');
    final figures = await settled(createContainer());
    expect(figures.stage, isA<ReviewWatchingFigures>());
    expect(figures.currentFigure?.name, 'Dile que no');

    repository.today = inProgressAt('songs');
    final songs = await settled(createContainer());
    expect(
      (songs.stage as ReviewListeningSongs).songs.single.title,
      'La vida es un carnaval',
    );
  });

  test('walks a whole session and grows the streak', () async {
    final container = createContainer();
    await settled(container);
    final controller = controllerOf(container);

    await controller.start();
    var state = container.read(reviewControllerProvider);
    expect(state.stage, isA<ReviewSelectingFigures>());
    expect(state.deadline, isNotNull);

    controller
      ..toggleFigure(12)
      ..toggleFigure(31)
      ..toggleFigure(13);
    final selecting =
        container.read(reviewControllerProvider).stage
            as ReviewSelectingFigures;
    expect(selecting.selectedIds, [12, 31]);
    expect(selecting.canContinue, isTrue);

    await controller.confirmFigures();
    expect(repository.selectedFigureIds, [12, 31]);
    expect(container.read(reviewControllerProvider).currentFigure?.id, 12);

    await controller.continueFigureReview();
    expect(container.read(reviewControllerProvider).currentFigure?.id, 31);

    await controller.continueFigureReview();
    expect(repository.viewedFigureIds, [12, 31]);
    expect(
      container.read(reviewControllerProvider).stage,
      isA<ReviewAnsweringQuiz>(),
    );

    await controller.answer(70);
    final answered =
        container.read(reviewControllerProvider).stage as ReviewAnsweringQuiz;
    expect(answered.result?.isCorrect, isTrue);
    expect(answered.selectedOptionId, 70);
    expect(answered.questionNumber, 1);

    await controller.continueQuiz();
    expect(
      container.read(reviewControllerProvider).stage,
      isA<ReviewListeningSongs>(),
    );

    await controller.finish();
    state = container.read(reviewControllerProvider);
    expect(repository.completeCalls, 1);
    expect((state.stage as ReviewCompleted).streakGrew, isTrue);
    expect(state.streak?.currentStreak, 4);
  });

  test('skips to the quiz when the level has no figures', () async {
    repository.figureOptions = [];
    final container = createContainer();
    await settled(container);

    await controllerOf(container).start();
    final selecting =
        container.read(reviewControllerProvider).stage
            as ReviewSelectingFigures;
    expect(selecting.requiredCount, 0);
    expect(selecting.canContinue, isTrue);

    await controllerOf(container).confirmFigures();

    expect(repository.selectedFigureIds, isNull);
    expect(
      container.read(reviewControllerProvider).stage,
      isA<ReviewAnsweringQuiz>(),
    );
  });

  test('start goes to the locked screen when today was used', () async {
    repository.startError = const ApiException(
      message: 'Ya usaste tu repaso de hoy. Vuelve mañana.',
      statusCode: 409,
      data: {'locked': true},
    );
    final container = createContainer();
    await settled(container);

    await controllerOf(container).start();

    final state = container.read(reviewControllerProvider);
    expect(state.stage, isA<ReviewLocked>());
    expect(state.errorMessage, isNull);
  });

  test('a 410 while answering moves to the expired screen', () async {
    repository.today = inProgressAt('quiz', answeredCount: 1);
    repository.answerError = const ApiException(
      message: 'Se acabó el tiempo de este repaso.',
      statusCode: 410,
    );
    final container = createContainer();
    await settled(container);

    await controllerOf(container).answer(71);

    final state = container.read(reviewControllerProvider);
    expect(state.stage, isA<ReviewExpired>());
    expect(state.selectedFigures, isNotEmpty);

    await controllerOf(container).showSongs();
    expect(
      container.read(reviewControllerProvider).stage,
      isA<ReviewListeningSongs>(),
    );
  });

  test('a rejected answer unmarks the option and shows why', () async {
    repository.today = inProgressAt('quiz', answeredCount: 1);
    repository.answerError = const ApiException(
      message: 'Ya respondiste esta pregunta.',
      statusCode: 409,
    );
    final container = createContainer();
    await settled(container);

    await controllerOf(container).answer(71);

    final state = container.read(reviewControllerProvider);
    final stage = state.stage as ReviewAnsweringQuiz;
    expect(stage.selectedOptionId, isNull);
    expect(stage.isAnswered, isFalse);
    expect(state.errorMessage, 'Ya respondiste esta pregunta.');
  });

  test('moves to the expired screen when the clock runs out', () async {
    repository.today = ReviewToday.fromJson(
      reviewTodayJson(
        status: 'in_progress',
        session: reviewSessionJson(remainingSeconds: 0),
      ),
    );
    final container = createContainer();

    await settled(container);
    await Future<void>.delayed(Duration.zero);

    final state = container.read(reviewControllerProvider);
    expect(state.stage, isA<ReviewExpired>());
    expect(state.selectedFigures, isEmpty);
  });

  test(
    'a session that already expired resumes on the expired screen',
    () async {
      repository.today = ReviewToday.fromJson(
        reviewTodayJson(
          status: 'in_progress',
          session: reviewSessionJson(
            nextStep: ReviewNextStep.expired.apiValue,
            expired: true,
            remainingSeconds: 0,
            selectedFigures: [sampleFigureJson],
          ),
        ),
      );

      final state = await settled(createContainer());

      expect(state.stage, isA<ReviewExpired>());
      expect(state.selectedFigures, hasLength(1));
    },
  );
}
