import 'review_session.dart';

/// Home of the review: whether today's review can start, is in progress or was
/// already used, plus the level and the streak. From `GET /review/today`.
class ReviewToday {
  const ReviewToday({
    required this.status,
    required this.level,
    required this.streak,
    this.session,
  });

  factory ReviewToday.fromJson(Map<String, dynamic> json) {
    final session = json['session'] as Map<String, dynamic>?;

    return ReviewToday(
      status: ReviewTodayStatus.fromApi(json['status'] as String),
      level: ReviewLevel.fromJson(json['level'] as Map<String, dynamic>),
      session: session == null ? null : ReviewSession.fromJson(session),
      streak: ReviewStreak.fromJson(json['streak'] as Map<String, dynamic>),
    );
  }

  final ReviewTodayStatus status;
  final ReviewLevel level;

  /// Only when [status] is [ReviewTodayStatus.inProgress].
  final ReviewSession? session;
  final ReviewStreak streak;
}

/// One review per local day of the academy.
enum ReviewTodayStatus {
  available('available'),
  inProgress('in_progress'),
  locked('locked');

  const ReviewTodayStatus(this.apiValue);

  final String apiValue;

  static ReviewTodayStatus fromApi(String value) {
    return values.firstWhere(
      (status) => status.apiValue == value,
      orElse: () =>
          throw FormatException('Estado de repaso desconocido: $value'),
    );
  }
}

/// Days in a row with a finished review.
class ReviewStreak {
  const ReviewStreak({
    required this.currentStreak,
    required this.recentDays,
    required this.nextDayStartsAt,
    this.lastReviewAt,
  });

  factory ReviewStreak.fromJson(Map<String, dynamic> json) {
    final lastReviewAt = json['last_review_at'] as String?;
    final recentDays = json['recent_days'] as List<dynamic>;

    return ReviewStreak(
      currentStreak: json['current_streak'] as int,
      lastReviewAt: lastReviewAt == null ? null : DateTime.parse(lastReviewAt),
      recentDays: [
        for (final day in recentDays)
          StreakDay.fromJson(day as Map<String, dynamic>),
      ],
      nextDayStartsAt: DateTime.parse(json['next_day_starts_at'] as String),
    );
  }

  /// 0 when the streak was broken.
  final int currentStreak;
  final DateTime? lastReviewAt;

  /// The last seven local days, oldest first.
  final List<StreakDay> recentDays;

  /// When the next local day starts, and with it the next review.
  final DateTime nextDayStartsAt;
}

class StreakDay {
  const StreakDay({required this.date, required this.completed});

  factory StreakDay.fromJson(Map<String, dynamic> json) {
    return StreakDay(
      date: DateTime.parse(json['date'] as String),
      completed: json['completed'] as bool,
    );
  }

  final DateTime date;
  final bool completed;
}
