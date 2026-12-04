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

/// "¿Te animas al quiz?": the quiz is optional. [question] is already loaded
/// for the "yes". The "no" is not saved, so resuming asks again.
class ReviewQuizOffer extends ReviewStage {
  const ReviewQuizOffer({
    required this.question,
    required this.answeredCount,
    required this.quizMax,
  });

  final QuizQuestion question;
  final int answeredCount;
  final int quizMax;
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

  /// The last question was answered: what follows are the figures.
  bool get isLastQuestion => isAnswered && answeredCount >= quizMax;

  /// For "Pregunta x de y".
  int get questionNumber =>
      min(isAnswered ? answeredCount : answeredCount + 1, quizMax);
}

/// The figures offered from one level, for the by-level tabs.
typedef FigureGroup = ({
  int levelId,
  String? levelName,
  List<ReviewFigure> figures,
});

class ReviewSelectingFigures extends ReviewStage {
  const ReviewSelectingFigures({
    required this.options,
    required this.selectionCount,
    required this.byLevel,
    required this.currentLevelId,
    this.selectedIds = const [],
  });

  final List<ReviewFigure> options;

  /// `figure_selection_count` of the session, as the server has it now.
  final int selectionCount;

  /// `figure_options_by_level`: the options come grouped by level.
  final bool byLevel;

  /// The student's level, to tell it apart from earlier ones.
  final int currentLevelId;
  final List<int> selectedIds;

  /// The figures to choose: [selectionCount], or all of them when fewer were
  /// offered. The server asks for exactly this many.
  int get requiredCount => min(selectionCount, options.length);

  /// With no options the student goes on to the music without choosing.
  bool get canContinue =>
      options.isEmpty || selectedIds.length == requiredCount;

  /// The options grouped by level, in the order they came (current level
  /// first, then the closest earlier ones).
  List<FigureGroup> get groups {
    final groups = <FigureGroup>[];
    for (final figure in options) {
      final index = groups.indexWhere(
        (group) => group.levelId == figure.levelId,
      );
      if (index == -1) {
        groups.add((
          levelId: figure.levelId,
          levelName: figure.levelName,
          figures: [figure],
        ));
      } else {
        groups[index].figures.add(figure);
      }
    }
    return groups;
  }

  /// Tabs per level only make sense with more than one level.
  bool get showsTabs => byLevel && groups.length > 1;

  ReviewSelectingFigures withSelected(List<int> selectedIds) {
    return ReviewSelectingFigures(
      options: options,
      selectionCount: selectionCount,
      byLevel: byLevel,
      currentLevelId: currentLevelId,
      selectedIds: selectedIds,
    );
  }
}

/// Reviewing the chosen figures; [index] points into
/// [ReviewState.selectedFigures]. The student can go back and forth.
class ReviewWatchingFigures extends ReviewStage {
  const ReviewWatchingFigures(this.index);

  final int index;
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

  /// The clock only runs in the quiz and while choosing and reviewing figures.
  /// The music and the end have no clock.
  bool get isTimed =>
      stage is ReviewQuizOffer ||
      stage is ReviewAnsweringQuiz ||
      stage is ReviewSelectingFigures ||
      stage is ReviewWatchingFigures;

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
