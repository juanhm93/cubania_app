import 'package:cubania_app/core/network/api_exception.dart';
import 'package:cubania_app/features/review/application/review_controller.dart';
import 'package:cubania_app/features/review/application/review_state.dart';
import 'package:cubania_app/features/review/data/review_local_store.dart';
import 'package:cubania_app/features/review/domain/review_session.dart';
import 'package:cubania_app/features/review/domain/review_today.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  late FakeReviewRepository repository;
  late InMemoryReviewLocalStore store;

  ProviderContainer createContainer() {
    final container = ProviderContainer(
      overrides: [
        reviewRepositoryProvider.overrideWithValue(repository),
        reviewLocalStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
    container.listen(reviewControllerProvider, (_, _) {});
    return container;
  }

  ReviewController controllerOf(ProviderContainer container) =>
      container.read(reviewControllerProvider.notifier);

  ReviewState stateOf(ProviderContainer container) =>
      container.read(reviewControllerProvider);

  /// Lets the pending calls to the (fake) API finish.
  Future<ReviewState> settled(ProviderContainer container) async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
      final state = stateOf(container);
      if (state.stage is! ReviewLoading && !state.busy) return state;
    }
    return stateOf(container);
  }

  ReviewToday inProgressAt(
    String nextStep, {
    int answeredCount = 0,
    List<Map<String, dynamic>> selectedFigures = const [
      sampleFigureJson,
      sampleEarlierFigureJson,
    ],
  }) {
    return ReviewToday.fromJson(
      reviewTodayJson(
        status: 'in_progress',
        session: reviewSessionJson(
          nextStep: nextStep,
          answeredCount: answeredCount,
          selectedFigures: selectedFigures,
        ),
      ),
    );
  }

  setUp(() {
    repository = FakeReviewRepository()
      ..session = ReviewSession.fromJson(reviewSessionJson(nextStep: 'quiz'));
    store = InMemoryReviewLocalStore();
  });

  test('shows the home screen when today is available', () async {
    final state = await settled(createContainer());

    expect(state.stage, isA<ReviewHome>());
    expect(state.level?.name, 'Básico 1');
    expect(state.streak?.currentStreak, 3);
  });

  test('shows the locked screen when today was already used', () async {
    repository.today = ReviewToday.fromJson(reviewTodayJson(status: 'locked'));

    expect((await settled(createContainer())).stage, isA<ReviewLocked>());
    expect(repository.fetchedSessionIds, isEmpty);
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

    expect(stateOf(container).stage, isA<ReviewHome>());
  });

  test('walks a whole session: quiz, figures, songs, done', () async {
    final container = createContainer();
    await settled(container);
    final controller = controllerOf(container);

    await controller.start();
    final offer = stateOf(container).stage as ReviewQuizOffer;
    expect(offer.question.id, 7);
    expect(stateOf(container).deadline, isNotNull);
    expect(store.session?.id, 9);

    controller.acceptQuiz();
    expect(stateOf(container).stage, isA<ReviewAnsweringQuiz>());

    await controller.answer(70);
    final answered = stateOf(container).stage as ReviewAnsweringQuiz;
    expect(answered.result?.isCorrect, isTrue);
    expect(answered.selectedOptionId, 70);
    expect(answered.questionNumber, 1);

    // No more questions: the figures, with the session read again first.
    await controller.continueQuiz();
    final selecting = stateOf(container).stage as ReviewSelectingFigures;
    expect(repository.fetchedSessionIds, [9]);
    expect(selecting.requiredCount, 2);

    controller
      ..toggleFigure(12)
      ..toggleFigure(31)
      ..toggleFigure(13);
    final picked = stateOf(container).stage as ReviewSelectingFigures;
    expect(picked.selectedIds, [12, 31]);
    expect(picked.canContinue, isTrue);

    await controller.confirmFigures();
    expect(repository.selectedFigureIds, [12, 31]);
    expect(stateOf(container).currentFigure?.id, 12);

    await controller.nextFigure();
    expect(stateOf(container).currentFigure?.id, 31);

    // Going back records nothing, and coming forward again doesn't repeat.
    controller.previousFigure();
    expect(stateOf(container).currentFigure?.id, 12);
    await controller.nextFigure();
    expect(repository.viewedFigureIds, [12]);

    // The last figure has no "next": the music, once confirmed.
    await controller.nextFigure();
    expect(stateOf(container).currentFigure?.id, 31);
    await controller.goToMusic();
    expect(repository.viewedFigureIds, [12, 31]);
    expect(store.session?.viewedFigureIds, {12, 31});
    expect(stateOf(container).stage, isA<ReviewListeningSongs>());

    await controller.finish();
    final state = stateOf(container);
    expect(repository.completeCalls, 1);
    expect((state.stage as ReviewCompleted).streakGrew, isTrue);
    expect(state.streak?.currentStreak, 4);
  });

  test('"No, a la acción" skips the quiz without answering', () async {
    final container = createContainer();
    await settled(container);

    await controllerOf(container).start();
    await controllerOf(container).declineQuiz();

    expect(stateOf(container).stage, isA<ReviewSelectingFigures>());
    expect(repository.answeredOptionIds, isEmpty);
  });

  test('resuming at the quiz asks again, even halfway through', () async {
    repository.today = inProgressAt(
      'quiz',
      answeredCount: 2,
      selectedFigures: const [],
    );

    final state = await settled(createContainer());

    final offer = state.stage as ReviewQuizOffer;
    expect(offer.answeredCount, 2);
  });

  test('goes to the figures when there are no questions', () async {
    repository.questions = [];
    final container = createContainer();
    await settled(container);

    await controllerOf(container).start();

    expect(stateOf(container).stage, isA<ReviewSelectingFigures>());
  });

  test('asks for as many figures as the course says, read live', () async {
    // The session started with 2, but the course now asks for 1.
    repository.fetchedSession = ReviewSession.fromJson(
      reviewSessionJson(nextStep: 'quiz', figureSelectionCount: 1),
    );
    final container = createContainer();
    await settled(container);

    await controllerOf(container).start();
    await controllerOf(container).declineQuiz();

    final selecting = stateOf(container).stage as ReviewSelectingFigures;
    expect(selecting.requiredCount, 1);
    expect(stateOf(container).session?.figureSelectionCount, 1);

    controllerOf(container)
      ..toggleFigure(12)
      ..toggleFigure(31);
    expect((stateOf(container).stage as ReviewSelectingFigures).selectedIds, [
      12,
    ]);
  });

  test('groups the options by level in by-level mode', () async {
    repository
      ..session = ReviewSession.fromJson(
        reviewSessionJson(figureOptionsByLevel: true, figureOptionsCount: 2),
      )
      ..today = ReviewToday.fromJson(
        reviewTodayJson(
          status: 'in_progress',
          session: reviewSessionJson(
            figureOptionsByLevel: true,
            figureOptionsCount: 2,
          ),
        ),
      );

    final state = await settled(createContainer());

    final selecting = state.stage as ReviewSelectingFigures;
    expect(selecting.showsTabs, isTrue);
    expect(selecting.groups.map((group) => group.levelId), [3, 2]);
    expect(selecting.groups.first.figures.map((figure) => figure.id), [12, 13]);
  });

  test('goes to the music when the level has no figures', () async {
    repository.figureOptions = [];
    final container = createContainer();
    await settled(container);

    await controllerOf(container).start();
    await controllerOf(container).declineQuiz();
    final selecting = stateOf(container).stage as ReviewSelectingFigures;
    expect(selecting.requiredCount, 0);
    expect(selecting.canContinue, isTrue);

    await controllerOf(container).confirmFigures();

    expect(repository.selectedFigureIds, isNull);
    expect(stateOf(container).stage, isA<ReviewListeningSongs>());
  });

  test('a rule of the review is shown as the server says it', () async {
    repository.selectFiguresError = const ApiException(
      message: 'Debes elegir exactamente 2 figuras.',
      statusCode: 422,
    );
    final container = createContainer();
    await settled(container);
    await controllerOf(container).start();
    await controllerOf(container).declineQuiz();

    controllerOf(container)
      ..toggleFigure(12)
      ..toggleFigure(31);
    await controllerOf(container).confirmFigures();

    expect(
      stateOf(container).errorMessage,
      'Debes elegir exactamente 2 figuras.',
    );

    repository.selectFiguresError = const ApiException(
      message: 'The level content ids field is required.',
      statusCode: 422,
      fieldErrors: {'level_content_ids': 'required'},
    );
    await controllerOf(container).confirmFigures();

    expect(
      stateOf(container).errorMessage,
      ReviewController.invalidDataMessage,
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

    final state = stateOf(container);
    expect(state.stage, isA<ReviewLocked>());
    expect(state.errorMessage, isNull);
  });

  test('a 410 in the quiz expires the session with no figures', () async {
    repository
      ..today = inProgressAt(
        'quiz',
        answeredCount: 1,
        selectedFigures: const [],
      )
      ..answerError = const ApiException(
        message: 'Se acabó el tiempo de este repaso.',
        statusCode: 410,
      );
    final container = createContainer();
    await settled(container);
    controllerOf(container).acceptQuiz();

    await controllerOf(container).answer(71);

    final state = stateOf(container);
    expect(state.stage, isA<ReviewExpired>());
    expect(state.selectedFigures, isEmpty);
  });

  test('an answer the server rejects with 409 moves on', () async {
    repository
      ..today = inProgressAt(
        'quiz',
        answeredCount: 1,
        selectedFigures: const [],
      )
      ..answerError = const ApiException(
        message: 'Ya respondiste esta pregunta.',
        statusCode: 409,
      );
    final container = createContainer();
    await settled(container);
    controllerOf(container).acceptQuiz();

    await controllerOf(container).answer(71);

    final state = stateOf(container);
    expect(state.errorMessage, 'Ya respondiste esta pregunta.');
    // That was the only question: on to the figures.
    expect(state.stage, isA<ReviewSelectingFigures>());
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

    final state = stateOf(container);
    expect(state.stage, isA<ReviewExpired>());
    expect(state.selectedFigures, isEmpty);
  });

  test('an expired session with figures can still go to the songs', () async {
    repository.today = inProgressAt(
      ReviewNextStep.expired.apiValue,
      selectedFigures: const [sampleFigureJson],
    );
    final container = createContainer();

    final state = await settled(container);
    expect(state.stage, isA<ReviewExpired>());
    expect(state.selectedFigures, hasLength(1));

    await controllerOf(container).showSongs();
    expect(stateOf(container).stage, isA<ReviewListeningSongs>());
  });

  test('a locked day returns to the saved session if it can finish', () async {
    repository
      ..today = ReviewToday.fromJson(reviewTodayJson(status: 'locked'))
      ..fetchedSession = ReviewSession.fromJson(
        reviewSessionJson(
          nextStep: 'expired',
          expired: true,
          remainingSeconds: 0,
          selectedFigures: [sampleFigureJson],
        ),
      );
    store.session = SavedReviewSession(
      id: 9,
      startedAt: DateTime.utc(2026, 10, 25, 14),
    );

    final state = await settled(createContainer());

    expect(repository.fetchedSessionIds, [9]);
    expect(state.stage, isA<ReviewExpired>());
    expect(state.selectedFigures, hasLength(1));
  });

  test('a locked day ignores a saved session that cannot finish', () async {
    repository
      ..today = ReviewToday.fromJson(reviewTodayJson(status: 'locked'))
      ..fetchedSession = ReviewSession.fromJson(
        reviewSessionJson(
          nextStep: 'expired',
          expired: true,
          remainingSeconds: 0,
        ),
      );
    store.session = SavedReviewSession(
      id: 9,
      startedAt: DateTime.utc(2026, 10, 25, 14),
    );

    expect((await settled(createContainer())).stage, isA<ReviewLocked>());
  });

  test('a locked day ignores a session saved yesterday', () async {
    repository.today = ReviewToday.fromJson(reviewTodayJson(status: 'locked'));
    store.session = SavedReviewSession(
      id: 8,
      startedAt: DateTime.utc(2026, 10, 24, 14),
    );

    expect((await settled(createContainer())).stage, isA<ReviewLocked>());
    expect(repository.fetchedSessionIds, isEmpty);
  });

  test(
    'figures recorded before closing the app are not recorded again',
    () async {
      repository.today = inProgressAt('review_figures');
      store.session = SavedReviewSession(
        id: 9,
        startedAt: DateTime.utc(2026, 10, 25, 14),
        viewedFigureIds: const {12},
      );
      final container = createContainer();
      await settled(container);

      await controllerOf(container).nextFigure();
      await controllerOf(container).goToMusic();

      expect(repository.viewedFigureIds, [31]);
    },
  );

  test('the welcome reminder shows once a day', () async {
    final container = createContainer();
    await settled(container);
    final controller = controllerOf(container);

    expect(await controller.shouldShowWelcome(), isTrue);
    await controller.markWelcomeShown();
    expect(await controller.shouldShowWelcome(), isFalse);

    store.welcomeDay = 'otro día';
    expect(await controller.shouldShowWelcome(), isTrue);
  });
}
