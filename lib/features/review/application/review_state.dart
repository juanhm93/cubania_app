import 'dart:math';

import '../domain/review_quiz.dart';
import '../domain/review_session.dart';
import '../domain/review_song.dart';
import '../domain/review_today.dart';

/// Which screen of the review the student is on.
sealed class ReviewStage {
  const ReviewStage();
}

/// Loading today's state from the server.
class ReviewLoading extends ReviewStage {
  const ReviewLoading();
}

/// Today's state could not be loaded (no connection, no active enrollment).
class ReviewLoadFailed extends ReviewStage {
  const ReviewLoadFailed(this.message);

  final String message;
}

/// Today's review can start.
class ReviewHome extends ReviewStage {
  const ReviewHome();
}

/// Today's review was already used; it opens again at `streak.nextDayStartsAt`.
class ReviewLocked extends ReviewStage {
  const ReviewLocked();
}

class ReviewSelectingFigures extends ReviewStage {
  const ReviewSelectingFigures({
    required this.options,
    this.selectedIds = const [],
  });

  static const int figuresToChoose = 2;

  final List<ReviewFigure> options;
  final List<int> selectedIds;

  /// Two figures, or all of them when fewer were offered.
  int get requiredCount => min(figuresToChoose, options.length);

  bool get canContinue => selectedIds.length == requiredCount;
}

/// Reviewing the chosen figures one by one; [index] points into
/// [ReviewState.selectedFigures].
class ReviewWatchingFigures extends ReviewStage {
  const ReviewWatchingFigures(this.index);

  final int index;
}

class ReviewAnsweringQuiz extends ReviewStage {
  const ReviewAnsweringQuiz({
    required this.question,
    required this.answeredCount,
    required this.quizMax,
    this.selectedOptionId,
    this.result,
  });

  final QuizQuestion question;

  /// Questions answered in the session, counting this one once answered.
  final int answeredCount;
  final int quizMax;

  /// The option the student tapped, while waiting for the answer and after it.
  final int? selectedOptionId;

  /// Null until the server answers.
  final QuizAnswerResult? result;

  bool get isAnswered => result != null;

  /// For "Pregunta x de y".
  int get questionNumber =>
      min(isAnswered ? answeredCount : answeredCount + 1, quizMax);
}

/// The time ran out. Songs and finishing are still allowed if the student
/// already chose their figures.
class ReviewExpired extends ReviewStage {
  const ReviewExpired();
}

class ReviewListeningSongs extends ReviewStage {
  const ReviewListeningSongs(this.songs);

  final List<ReviewSong> songs;
}

class ReviewCompleted extends ReviewStage {
  const ReviewCompleted({required this.streakGrew});

  /// Plays the "+1" on the streak.
  final bool streakGrew;
}

/// Everything the review screen shows.
class ReviewState {
  const ReviewState({
    required this.stage,
    this.level,
    this.streak,
    this.session,
    this.selectedFigures = const [],
    this.deadline,
    this.busy = false,
    this.errorMessage,
  });

  final ReviewStage stage;
  final ReviewLevel? level;
  final ReviewStreak? streak;

  /// Today's session, once started or resumed.
  final ReviewSession? session;

  /// The figures the student chose for [session].
  final List<ReviewFigure> selectedFigures;

  /// When the session's time runs out, by this phone's clock.
  final DateTime? deadline;

  /// A request is in flight; buttons stay disabled.
  final bool busy;

  /// Shown above the current stage; cleared on the next action.
  final String? errorMessage;

  /// The clock only matters while choosing and reviewing figures and in the quiz.
  bool get isTimed =>
      stage is ReviewSelectingFigures ||
      stage is ReviewWatchingFigures ||
      stage is ReviewAnsweringQuiz;

  ReviewFigure? get currentFigure => switch (stage) {
    ReviewWatchingFigures(:final index) when index < selectedFigures.length =>
      selectedFigures[index],
    _ => null,
  };

  ReviewState copyWith({
    ReviewStage? stage,
    ReviewLevel? level,
    ReviewStreak? streak,
    ReviewSession? session,
    List<ReviewFigure>? selectedFigures,
    DateTime? deadline,
    bool? busy,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ReviewState(
      stage: stage ?? this.stage,
      level: level ?? this.level,
      streak: streak ?? this.streak,
      session: session ?? this.session,
      selectedFigures: selectedFigures ?? this.selectedFigures,
      deadline: deadline ?? this.deadline,
      busy: busy ?? this.busy,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
