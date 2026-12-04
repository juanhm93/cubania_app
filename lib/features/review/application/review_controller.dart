import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../auth/application/auth_controller.dart';
import '../data/review_local_store.dart';
import '../data/review_repository.dart';
import '../domain/review_session.dart';
import '../domain/review_song.dart';
import '../domain/review_today.dart';
import 'review_state.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => ReviewRepository(ref.watch(apiClientProvider)),
);

final reviewLocalStoreProvider = Provider<ReviewLocalStore>(
  (ref) => SharedPreferencesReviewLocalStore(),
);

/// Disposed when the review screen goes away, so coming back loads today's
/// state again and resumes the session where the server says.
final reviewControllerProvider =
    NotifierProvider.autoDispose<ReviewController, ReviewState>(
      ReviewController.new,
    );

/// Runs the daily review: loads today's state, walks the session step by step
/// (optional quiz → figures → songs → done) and watches the clock.
///
/// The server decides where a session continues (`next_step`), and its 409 and
/// 410 answers become the locked and expired screens.
class ReviewController extends Notifier<ReviewState> {
  static const String invalidDataMessage =
      'Revisa los datos e intenta de nuevo.';

  Timer? _expiryTimer;

  /// Today's session as this phone remembers it, with the figures already
  /// recorded as seen.
  SavedReviewSession? _saved;

  ReviewRepository get _repository => ref.read(reviewRepositoryProvider);

  ReviewLocalStore get _store => ref.read(reviewLocalStoreProvider);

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
          await _resumeLockedSession(today.streak);
        case _:
          _setStage(const ReviewHome());
      }
    });
  }

  /// Whether to show the welcome reminder before starting: once a day.
  Future<bool> shouldShowWelcome() async {
    final day = _academyDay;
    if (day == null) return true;

    try {
      return await _store.readWelcomeDay() != day;
    } on Object {
      return true;
    }
  }

  Future<void> markWelcomeShown() async {
    final day = _academyDay;
    if (day == null) return;

    try {
      await _store.writeWelcomeDay(day);
    } on Object {
      // Worst case the reminder shows again today.
    }
  }

  /// Starts today's session, or resumes the one in progress.
  Future<void> start() => _run(() async {
    final session = await _repository.startSession();
    if (!ref.mounted) return;

    await _resume(session);
  });

  /// "Sí, me animo": the first question is already loaded.
  void acceptQuiz() {
    final stage = state.stage;
    if (stage is! ReviewQuizOffer || state.busy) return;

    _setStage(
      ReviewAnsweringQuiz(
        question: stage.question,
        answeredCount: stage.answeredCount,
        quizMax: stage.quizMax,
      ),
    );
  }

  /// "No, a la acción": straight to the figures. Not saved on the server, so
  /// resuming the session offers the quiz again.
  Future<void> declineQuiz() => _run(() async {
    if (state.stage is! ReviewQuizOffer) return;

    await _showFigureOptions();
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
      } on ApiException catch (exception) {
        if (!ref.mounted) return;

        // Already answered, or the quiz is full: say so and move on.
        if (exception.statusCode == 409 && exception.data['locked'] != true) {
          state = state.copyWith(errorMessage: exception.message);
          await _nextQuestion();
          return;
        }

        if (state.stage is ReviewAnsweringQuiz) {
          state = state.copyWith(stage: stage);
        }
        rethrow;
      }
    });
  }

  /// The next question, or the figures when the quiz is over.
  Future<void> continueQuiz() => _run(_nextQuestion);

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

    state = state.copyWith(stage: stage.withSelected(selectedIds));
  }

  /// Saves the chosen figures (once: the choice can't be undone), or goes to
  /// the music when the level has none.
  Future<void> confirmFigures() => _run(() async {
    final stage = state.stage;
    final session = state.session;
    if (stage is! ReviewSelectingFigures || session == null) return;

    // Nothing to choose: POST figures would always fail.
    if (stage.options.isEmpty) {
      await _showSongs();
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

  /// Back one figure. Records nothing.
  void previousFigure() {
    final stage = state.stage;
    if (stage is! ReviewWatchingFigures || stage.index == 0 || state.busy) {
      return;
    }

    _setStage(ReviewWatchingFigures(stage.index - 1));
  }

  /// Records the current figure as seen (once) and shows the next one. The
  /// last figure goes on with [goToMusic], after the student confirms.
  Future<void> nextFigure() => _run(() async {
    final stage = state.stage;
    final figure = state.currentFigure;
    if (stage is! ReviewWatchingFigures || figure == null) return;
    if (stage.index >= state.selectedFigures.length - 1) return;

    await _recordView(figure.id);
    if (!ref.mounted) return;

    _setStage(ReviewWatchingFigures(stage.index + 1));
  });

  /// From the last figure: records it and moves to the songs. After this the
  /// figures can't be seen again today.
  Future<void> goToMusic() => _run(() async {
    final figure = state.currentFigure;
    if (state.stage is! ReviewWatchingFigures) return;

    if (figure != null) {
      await _recordView(figure.id);
      if (!ref.mounted) return;
    }

    await _showSongs();
  });

  /// From the expired screen: the songs are still available.
  Future<void> showSongs() => _run(_showSongs);

  /// A fresh signed URL for [songId]. Does not change the state: the player
  /// handles its own loading and errors.
  Future<ReviewSongAudioUrl> loadSongAudioUrl(
    int songId, {
    SongAudioPurpose purpose = SongAudioPurpose.stream,
  }) {
    return _repository.fetchSongAudioUrl(songId, purpose: purpose);
  }

  /// A fresh signed URL for the MP4 of [figureId] in the current session.
  /// Does not change the state: the video player handles its own loading and
  /// errors.
  Future<FigureVideoUrl> loadFigureVideoUrl(int figureId) {
    final session = state.session;
    if (session == null) {
      return Future.error(StateError('No hay una sesión de repaso activa.'));
    }

    return _repository.fetchFigureVideoUrl(session.id, figureId);
  }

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

  /// One academy day, as the streak sees it: its end is unique per day.
  String? get _academyDay =>
      state.streak?.nextDayStartsAt.toUtc().toIso8601String();

  /// Continues [session] at its `next_step`. The session always comes
  /// straight from the server here, so it is up to date.
  Future<void> _resume(ReviewSession session) async {
    _applySession(session, withSelectedFigures: true);
    await _remember(session);
    if (!ref.mounted) return;

    switch (session.nextStep) {
      case ReviewNextStep.completed:
        _setStage(const ReviewCompleted(streakGrew: false));
      case ReviewNextStep.songs:
        await _showSongs();
      case ReviewNextStep.expired:
        _expire();
      case ReviewNextStep.reviewFigures:
        _setStage(const ReviewWatchingFigures(0));
      case ReviewNextStep.quiz:
        await _offerQuiz();
      case ReviewNextStep.selectFigures:
        await _showFigureOptions(refreshSession: false);
    }
  }

  /// `/review/today` says `locked` without the session once it expired. If
  /// this phone started today's session and it can still be finished (figures
  /// chosen), take the student back to it.
  Future<void> _resumeLockedSession(ReviewStreak streak) async {
    final saved = await _readSaved();
    if (!ref.mounted) return;

    if (saved == null || !saved.isOfDayEndingAt(streak.nextDayStartsAt)) {
      _setStage(const ReviewLocked());
      return;
    }

    final ReviewSession session;
    try {
      session = await _repository.fetchSession(saved.id);
    } on ApiException catch (exception) {
      if (exception.isUnauthenticated) rethrow;
      if (ref.mounted) _setStage(const ReviewLocked());
      return;
    }
    if (!ref.mounted) return;

    final canStillFinish =
        session.nextStep == ReviewNextStep.songs ||
        (session.nextStep == ReviewNextStep.expired &&
            session.selectedFigures.isNotEmpty);

    if (!canStillFinish) {
      _setStage(const ReviewLocked());
      return;
    }

    await _resume(session);
  }

  /// Asks "¿Te animas al quiz?" with the first question ready, or goes to the
  /// figures when there are no questions left.
  Future<void> _offerQuiz() async {
    final session = state.session;
    if (session == null) return;

    final question = await _repository.fetchNextQuestion(session.id);
    if (!ref.mounted) return;

    if (question == null) {
      await _showFigureOptions();
      return;
    }

    _setStage(
      ReviewQuizOffer(
        question: question,
        answeredCount: session.quizAnsweredCount,
        quizMax: session.quizMax,
      ),
    );
  }

  /// Shows the next question, or the figures when the quiz is over.
  Future<void> _nextQuestion() async {
    final session = state.session;
    if (session == null) return;

    final question = await _repository.fetchNextQuestion(session.id);
    if (!ref.mounted) return;

    if (question == null) {
      await _showFigureOptions();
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

  /// Loads the figures to choose from. The course may have changed how many
  /// to choose, so the session is read again first unless it just arrived.
  Future<void> _showFigureOptions({bool refreshSession = true}) async {
    var session = state.session;
    if (session == null) return;

    if (refreshSession) {
      session = await _repository.fetchSession(session.id);
      if (!ref.mounted) return;

      final stillChoosing =
          session.nextStep == ReviewNextStep.selectFigures ||
          session.nextStep == ReviewNextStep.quiz;
      if (!stillChoosing) {
        await _resume(session);
        return;
      }
      _applySession(session);
    }

    final options = await _repository.fetchFigureOptions(session.id);
    if (!ref.mounted) return;

    _setStage(
      ReviewSelectingFigures(
        options: options,
        selectionCount: session.figureSelectionCount,
        byLevel: session.figureOptionsByLevel,
        currentLevelId: session.levelId,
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

  /// Records [figureId] as seen, once per session: each call adds a row on
  /// the server, and going back and forth must not count twice.
  Future<void> _recordView(int figureId) async {
    final session = state.session;
    if (session == null) return;

    final saved = _saved?.id == session.id
        ? _saved!
        : SavedReviewSession(id: session.id, startedAt: session.startedAt);
    if (saved.viewedFigureIds.contains(figureId)) return;

    await _repository.recordFigureView(session.id, figureId);
    if (!ref.mounted) return;

    _saved = saved.withViewedFigure(figureId);
    await _writeSaved(_saved!);
  }

  /// Keeps the session and restarts the clock from its `remaining_seconds`,
  /// which is right even when this phone's clock is not.
  void _applySession(
    ReviewSession session, {
    bool withSelectedFigures = false,
  }) {
    state = state.copyWith(
      session: session,
      level: session.level,
      selectedFigures: withSelectedFigures ? session.selectedFigures : null,
      deadline: DateTime.now().add(Duration(seconds: session.remainingSeconds)),
    );
  }

  /// Saves the session id on the phone, keeping the figures already recorded
  /// when it is the same session.
  Future<void> _remember(ReviewSession session) async {
    if (_saved?.id == session.id) return;

    final saved = await _readSaved();
    if (saved?.id == session.id) {
      _saved = saved;
      return;
    }

    _saved = SavedReviewSession(id: session.id, startedAt: session.startedAt);
    await _writeSaved(_saved!);
  }

  Future<SavedReviewSession?> _readSaved() async {
    try {
      return await _store.readSession();
    } on Object {
      return null;
    }
  }

  Future<void> _writeSaved(SavedReviewSession session) async {
    try {
      await _store.writeSession(session);
    } on Object {
      // Remembering is a convenience: the review goes on without it.
    }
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

    // A 422 with `errors` is a field check; one with only `message` is a rule
    // of the review ("Debes elegir exactamente 2 figuras."), shown as is.
    final message =
        exception.statusCode == 422 && exception.fieldErrors.isNotEmpty
        ? invalidDataMessage
        : exception.message;
    state = state.copyWith(errorMessage: message);
  }
}
