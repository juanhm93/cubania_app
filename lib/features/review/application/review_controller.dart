import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../auth/application/auth_controller.dart';
import '../data/review_repository.dart';
import '../domain/review_session.dart';
import '../domain/review_today.dart';
import 'review_state.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => ReviewRepository(ref.watch(apiClientProvider)),
);

/// Disposed when the review screen goes away, so coming back loads today's
/// state again and resumes the session where the server says.
final reviewControllerProvider =
    NotifierProvider.autoDispose<ReviewController, ReviewState>(
      ReviewController.new,
    );

/// Runs the daily review: loads today's state, walks the session step by step
/// (figures → quiz → songs → done) and watches the clock.
///
/// The server decides where a session continues (`next_step`), and its 409 and
/// 410 answers become the locked and expired screens.
class ReviewController extends Notifier<ReviewState> {
  Timer? _expiryTimer;

  ReviewRepository get _repository => ref.read(reviewRepositoryProvider);

  @override
  ReviewState build() {
    ref.onDispose(() => _expiryTimer?.cancel());
    Future.microtask(refresh);
    return const ReviewState(stage: ReviewLoading());
  }

  /// Loads today's state and resumes the session in progress, if any.
  Future<void> refresh() async {
    if (state.stage is ReviewLoadFailed) {
      state = state.copyWith(stage: const ReviewLoading());
    }

    await _run(() async {
      final today = await _repository.fetchToday();
      if (!ref.mounted) return;

      _expiryTimer?.cancel();
      state = ReviewState(
        stage: state.stage,
        level: today.level,
        streak: today.streak,
        busy: true,
      );

      switch ((today.status, today.session)) {
        case (ReviewTodayStatus.inProgress, final ReviewSession session):
          await _resume(session);
        case (ReviewTodayStatus.locked, _):
          _setStage(const ReviewLocked());
        case _:
          _setStage(const ReviewHome());
      }
    });
  }

  /// Starts today's session, or resumes the one in progress.
  Future<void> start() => _run(() async {
    final session = await _repository.startSession();
    if (!ref.mounted) return;

    await _resume(session);
  });

  void toggleFigure(int figureId) {
    final stage = state.stage;
    if (stage is! ReviewSelectingFigures || state.busy) return;

    final selectedIds = [...stage.selectedIds];
    if (selectedIds.contains(figureId)) {
      selectedIds.remove(figureId);
    } else if (selectedIds.length < stage.requiredCount) {
      selectedIds.add(figureId);
    } else {
      return;
    }

    state = state.copyWith(
      stage: ReviewSelectingFigures(
        options: stage.options,
        selectedIds: selectedIds,
      ),
    );
  }

  /// Saves the chosen figures, or skips to the quiz when the level has none.
  Future<void> confirmFigures() => _run(() async {
    final stage = state.stage;
    final session = state.session;
    if (stage is! ReviewSelectingFigures || session == null) return;

    if (stage.options.isEmpty) {
      await _nextQuestion();
      return;
    }

    if (!stage.canContinue) return;

    final figures = await _repository.selectFigures(
      session.id,
      stage.selectedIds,
    );
    if (!ref.mounted) return;

    state = state.copyWith(selectedFigures: figures);
    _setStage(const ReviewWatchingFigures(0));
  });

  /// Records the current figure as reviewed and shows the next one, or the
  /// quiz after the last.
  Future<void> continueFigureReview() => _run(() async {
    final stage = state.stage;
    final session = state.session;
    final figure = state.currentFigure;
    if (stage is! ReviewWatchingFigures || session == null) return;

    if (figure != null) {
      await _repository.recordFigureView(session.id, figure.id);
      if (!ref.mounted) return;
    }

    if (stage.index < state.selectedFigures.length - 1) {
      _setStage(ReviewWatchingFigures(stage.index + 1));
      return;
    }

    await _nextQuestion();
  });

  Future<void> answer(int optionId) async {
    final stage = state.stage;
    final session = state.session;
    if (stage is! ReviewAnsweringQuiz || stage.isAnswered || session == null) {
      return;
    }

    await _run(() async {
      // Mark the option right away; the colors come with the server's answer.
      state = state.copyWith(
        stage: ReviewAnsweringQuiz(
          question: stage.question,
          answeredCount: stage.answeredCount,
          quizMax: stage.quizMax,
          selectedOptionId: optionId,
        ),
      );

      try {
        final result = await _repository.answerQuestion(
          sessionId: session.id,
          questionId: stage.question.id,
          optionId: optionId,
        );
        if (!ref.mounted) return;

        _setStage(
          ReviewAnsweringQuiz(
            question: stage.question,
            answeredCount: result.answeredCount,
            quizMax: result.quizMax,
            selectedOptionId: optionId,
            result: result,
          ),
        );
      } on ApiException {
        if (ref.mounted && state.stage is ReviewAnsweringQuiz) {
          state = state.copyWith(stage: stage);
        }
        rethrow;
      }
    });
  }

  Future<void> continueQuiz() => _run(_nextQuestion);

  /// From the expired screen: the songs are still available.
  Future<void> showSongs() => _run(_showSongs);

  /// Finishes the session and counts the day in the streak.
  Future<void> finish() => _run(() async {
    final session = state.session;
    if (session == null) return;

    final previousStreak = state.streak?.currentStreak ?? 0;
    final completion = await _repository.completeSession(session.id);
    if (!ref.mounted) return;

    state = state.copyWith(
      session: completion.session,
      streak: completion.streak,
    );
    _setStage(
      ReviewCompleted(
        streakGrew: completion.streak.currentStreak > previousStreak,
      ),
    );
  });

  /// Moves to the expired screen if the time ran out. The screen also calls it
  /// when the app returns to the foreground: timers can fire late after the
  /// phone sleeps.
  void checkExpiry() {
    final deadline = state.deadline;
    if (!state.isTimed || deadline == null) return;

    if (DateTime.now().isBefore(deadline)) {
      _scheduleExpiry();
      return;
    }

    _expire();
  }

  Future<void> _resume(ReviewSession session) async {
    state = state.copyWith(
      session: session,
      level: session.level,
      selectedFigures: session.selectedFigures,
      deadline: DateTime.now().add(Duration(seconds: session.remainingSeconds)),
    );

    switch (session.nextStep) {
      case ReviewNextStep.selectFigures:
        final options = await _repository.fetchFigureOptions(session.id);
        if (!ref.mounted) return;
        _setStage(ReviewSelectingFigures(options: options));
      case ReviewNextStep.reviewFigures:
        _setStage(const ReviewWatchingFigures(0));
      case ReviewNextStep.quiz:
        await _nextQuestion();
      case ReviewNextStep.songs:
        await _showSongs();
      case ReviewNextStep.expired:
        _expire();
      case ReviewNextStep.completed:
        _setStage(const ReviewCompleted(streakGrew: false));
    }
  }

  /// Shows the next question, or the songs when the quiz is over.
  Future<void> _nextQuestion() async {
    final session = state.session;
    if (session == null) return;

    final question = await _repository.fetchNextQuestion(session.id);
    if (!ref.mounted) return;

    if (question == null) {
      await _showSongs();
      return;
    }

    final answeredCount = switch (state.stage) {
      ReviewAnsweringQuiz(:final answeredCount) => answeredCount,
      _ => session.quizAnsweredCount,
    };

    _setStage(
      ReviewAnsweringQuiz(
        question: question,
        answeredCount: answeredCount,
        quizMax: session.quizMax,
      ),
    );
  }

  Future<void> _showSongs() async {
    final session = state.session;
    if (session == null) return;

    final songs = await _repository.fetchSongs(session.id);
    if (!ref.mounted) return;

    _setStage(ReviewListeningSongs(songs));
  }

  void _setStage(ReviewStage stage) {
    state = state.copyWith(stage: stage);
    _scheduleExpiry();
  }

  void _scheduleExpiry() {
    _expiryTimer?.cancel();

    final deadline = state.deadline;
    if (!state.isTimed || deadline == null) return;

    _expiryTimer = Timer(deadline.difference(DateTime.now()), checkExpiry);
  }

  void _expire() {
    _expiryTimer?.cancel();
    state = state.copyWith(stage: const ReviewExpired());
  }

  /// Runs one action at a time, with [ReviewState.busy] on while it lasts.
  Future<void> _run(Future<void> Function() action) async {
    if (state.busy) return;

    state = state.copyWith(busy: true, clearError: true);

    try {
      await action();
    } on ApiException catch (exception) {
      if (ref.mounted) _handleError(exception);
    } finally {
      if (ref.mounted) state = state.copyWith(busy: false);
    }
  }

  void _handleError(ApiException exception) {
    // The API client already sent the student back to login.
    if (exception.isUnauthenticated) return;

    if (exception.statusCode == 409 && exception.data['locked'] == true) {
      _expiryTimer?.cancel();
      state = ReviewState(
        stage: const ReviewLocked(),
        level: state.level,
        streak: state.streak,
      );
      return;
    }

    if (exception.isGone) {
      _expire();
      return;
    }

    if (state.stage is ReviewLoading) {
      state = state.copyWith(stage: ReviewLoadFailed(exception.message));
      return;
    }

    state = state.copyWith(errorMessage: exception.message);
  }
}
