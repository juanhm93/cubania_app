/// A daily review session, as returned by `/review/today` and `/review/sessions`.
class ReviewSession {
  const ReviewSession({
    required this.id,
    required this.levelId,
    required this.startedAt,
    required this.expiresAt,
    required this.durationSeconds,
    required this.remainingSeconds,
    required this.expired,
    required this.nextStep,
    required this.quizMax,
    required this.quizAnsweredCount,
    required this.level,
    required this.selectedFigures,
    this.completedAt,
  });

  factory ReviewSession.fromJson(Map<String, dynamic> json) {
    final completedAt = json['completed_at'] as String?;
    final figures = json['selected_figures'] as List<dynamic>;

    return ReviewSession(
      id: json['id'] as int,
      levelId: json['level_id'] as int,
      startedAt: DateTime.parse(json['started_at'] as String),
      expiresAt: DateTime.parse(json['expires_at'] as String),
      durationSeconds: json['duration_seconds'] as int,
      remainingSeconds: json['remaining_seconds'] as int,
      expired: json['expired'] as bool,
      completedAt: completedAt == null ? null : DateTime.parse(completedAt),
      nextStep: ReviewNextStep.fromApi(json['next_step'] as String),
      quizMax: json['quiz_max'] as int,
      quizAnsweredCount: json['quiz_answered_count'] as int,
      level: ReviewLevel.fromJson(json['level'] as Map<String, dynamic>),
      selectedFigures: [
        for (final figure in figures)
          ReviewFigure.fromJson(figure as Map<String, dynamic>),
      ],
    );
  }

  final int id;
  final int levelId;
  final DateTime startedAt;
  final DateTime expiresAt;
  final int durationSeconds;

  /// Seconds left when the server answered. The countdown starts from this
  /// instead of [expiresAt], so a phone with a wrong clock still counts right.
  final int remainingSeconds;

  final bool expired;
  final DateTime? completedAt;
  final ReviewNextStep nextStep;

  /// How many quiz questions the session has at most.
  final int quizMax;
  final int quizAnsweredCount;
  final ReviewLevel level;

  /// The figures the student chose; empty until they choose.
  final List<ReviewFigure> selectedFigures;
}

/// Where the student should continue a session. The backend works it out, so
/// every client resumes the same way: figures → quiz → songs → done.
enum ReviewNextStep {
  selectFigures('select_figures'),
  reviewFigures('review_figures'),
  quiz('quiz'),
  songs('songs'),
  expired('expired'),
  completed('completed');

  const ReviewNextStep(this.apiValue);

  final String apiValue;

  static ReviewNextStep fromApi(String value) {
    return values.firstWhere(
      (step) => step.apiValue == value,
      orElse: () => throw FormatException('Paso de repaso desconocido: $value'),
    );
  }
}

/// The level being reviewed and how long its review lasts.
class ReviewLevel {
  const ReviewLevel({
    required this.id,
    required this.name,
    required this.slug,
    required this.reviewDurationSeconds,
  });

  factory ReviewLevel.fromJson(Map<String, dynamic> json) {
    return ReviewLevel(
      id: json['id'] as int,
      name: json['name'] as String,
      slug: json['slug'] as String,
      reviewDurationSeconds: json['review_duration_seconds'] as int,
    );
  }

  final int id;
  final String name;
  final String slug;
  final int reviewDurationSeconds;

  int get reviewMinutes => (reviewDurationSeconds / 60).round();
}

/// A dance figure to choose and review, with its video.
class ReviewFigure {
  const ReviewFigure({
    required this.id,
    required this.levelId,
    required this.name,
    this.levelName,
    this.description,
    this.videoUrl,
    this.youtubeVideoId,
  });

  factory ReviewFigure.fromJson(Map<String, dynamic> json) {
    return ReviewFigure(
      id: json['id'] as int,
      levelId: json['level_id'] as int,
      levelName: json['level_name'] as String?,
      name: json['name'] as String,
      description: json['description'] as String?,
      videoUrl: json['video_url'] as String?,
      youtubeVideoId: json['youtube_video_id'] as String?,
    );
  }

  final int id;

  /// When it differs from the session's level, the figure is from an earlier level.
  final int levelId;
  final String? levelName;
  final String name;
  final String? description;
  final String? videoUrl;

  /// Ready for the player; null when the figure has no YouTube video.
  final String? youtubeVideoId;
}
