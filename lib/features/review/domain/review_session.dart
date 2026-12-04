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
    required this.figureOptionsCount,
    required this.figureSelectionCount,
    required this.figureOptionsByLevel,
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
      figureOptionsCount: json['figure_options_count'] as int? ?? 4,
      figureSelectionCount: json['figure_selection_count'] as int? ?? 2,
      figureOptionsByLevel: json['figure_options_by_level'] as bool? ?? false,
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

  /// The real length of this session, with the course's settings applied.
  /// Fixed when the session starts. Not `level.reviewDurationSeconds`, which
  /// is only the level's default.
  final int durationSeconds;

  /// Seconds left when the server answered. The countdown starts from this
  /// instead of [expiresAt], so a phone with a wrong clock still counts right.
  final int remainingSeconds;

  final bool expired;
  final DateTime? completedAt;
  final ReviewNextStep nextStep;

  /// Figures offered; in by-level mode, per level. Each course can change it.
  final int figureOptionsCount;

  /// Figures the student must choose, in total. Each course can change it, and
  /// the server reads it live, so refresh the session before choosing.
  final int figureSelectionCount;

  /// The options come grouped by level (current first) and the student may
  /// mix levels; the total is what counts.
  final bool figureOptionsByLevel;

  /// How many quiz questions the session has at most.
  final int quizMax;
  final int quizAnsweredCount;
  final ReviewLevel level;

  /// The figures the student chose; empty until they choose.
  final List<ReviewFigure> selectedFigures;
}

/// Where the student should continue a session. The backend works it out, so
/// every client resumes the same way: quiz (optional) → figures → songs → done.
enum ReviewNextStep {
  quiz('quiz'),
  selectFigures('select_figures'),
  reviewFigures('review_figures'),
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

/// The level being reviewed. Its [reviewDurationSeconds] is the level's
/// default: a course may set another one, so time a session with
/// [ReviewSession.durationSeconds].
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
    this.video = const FigureVideoFile.none(),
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
      video: FigureVideoFile.fromJson(json['video'] as Map<String, dynamic>?),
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

  /// The figure's own MP4 in the bucket ("Canal 2").
  final FigureVideoFile video;

  /// YouTube ("Canal 1"), the MP4 ("Canal 2") or both.
  bool get hasAnyVideo => youtubeVideoId != null || video.available;
}

/// The figure's own MP4 in the private bucket ("Canal 2"). Never carries the
/// URL: it is signed, expires, and is asked for only when Canal 2 is used.
class FigureVideoFile {
  const FigureVideoFile({
    required this.available,
    required this.version,
    this.sizeBytes,
    this.durationSeconds,
  });

  const FigureVideoFile.none()
    : available = false,
      version = 0,
      sizeBytes = null,
      durationSeconds = null;

  /// Older responses have no `video` block: no MP4.
  factory FigureVideoFile.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const FigureVideoFile.none();

    return FigureVideoFile(
      available: json['available'] as bool? ?? false,
      version: json['version'] as int? ?? 0,
      sizeBytes: json['size_bytes'] as int?,
      durationSeconds: json['duration_seconds'] as int?,
    );
  }

  final bool available;
  final int version;
  final int? sizeBytes;
  final int? durationSeconds;
}

/// A signed, temporary URL to play a figure's MP4. It never outlives the
/// session. Use it as is, without the API's headers: they break the signature.
class FigureVideoUrl {
  const FigureVideoUrl({
    required this.url,
    required this.expiresAt,
    this.version,
  });

  factory FigureVideoUrl.fromJson(Map<String, dynamic> json) {
    return FigureVideoUrl(
      url: json['url'] as String,
      expiresAt: DateTime.parse(json['expires_at'] as String),
      version: json['version'] as int?,
    );
  }

  final String url;
  final DateTime expiresAt;
  final int? version;

  /// True when the URL expires within [margin], so it is not worth using.
  bool expiresSoon({Duration margin = const Duration(minutes: 1)}) =>
      DateTime.now().add(margin).isAfter(expiresAt);
}
