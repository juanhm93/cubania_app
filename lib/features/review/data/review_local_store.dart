import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Today's session as this phone remembers it.
///
/// Once a session expires, `/review/today` answers `locked` without it, yet a
/// student who chose their figures can still listen to the songs and finish.
/// No endpoint gives its id back, so the app keeps it here.
class SavedReviewSession {
  const SavedReviewSession({
    required this.id,
    required this.startedAt,
    this.viewedFigureIds = const {},
  });

  factory SavedReviewSession.fromJson(Map<String, dynamic> json) {
    final viewed = json['viewed_figure_ids'] as List<dynamic>? ?? const [];

    return SavedReviewSession(
      id: json['id'] as int,
      startedAt: DateTime.parse(json['started_at'] as String),
      viewedFigureIds: {for (final id in viewed) id as int},
    );
  }

  final int id;
  final DateTime startedAt;

  /// Figures already recorded as seen. Each call to the view endpoint adds a
  /// row, so the app records each figure once per session.
  final Set<int> viewedFigureIds;

  /// Whether the session started on the academy day that ends at
  /// [nextDayStartsAt] (from the streak). Avoids working out the academy's
  /// time zone on the phone.
  bool isOfDayEndingAt(DateTime nextDayStartsAt) {
    final dayStart = nextDayStartsAt.subtract(const Duration(days: 1));

    return !startedAt.isBefore(dayStart) && startedAt.isBefore(nextDayStartsAt);
  }

  SavedReviewSession withViewedFigure(int figureId) {
    return SavedReviewSession(
      id: id,
      startedAt: startedAt,
      viewedFigureIds: {...viewedFigureIds, figureId},
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'started_at': startedAt.toUtc().toIso8601String(),
    'viewed_figure_ids': viewedFigureIds.toList(),
  };
}

/// What the review keeps on the phone between launches.
abstract class ReviewLocalStore {
  Future<SavedReviewSession?> readSession();

  Future<void> writeSession(SavedReviewSession session);

  /// The day the welcome reminder was last shown, as given to [writeWelcomeDay].
  Future<String?> readWelcomeDay();

  Future<void> writeWelcomeDay(String day);
}

class SharedPreferencesReviewLocalStore implements ReviewLocalStore {
  SharedPreferencesReviewLocalStore([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const String _sessionKey = 'cubania_review_session';
  static const String _welcomeKey = 'cubania_review_welcome_day';

  final SharedPreferencesAsync _preferences;

  @override
  Future<SavedReviewSession?> readSession() async {
    final raw = await _preferences.getString(_sessionKey);
    if (raw == null) return null;

    try {
      return SavedReviewSession.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } on Object {
      // Written by an older version, or damaged: as if there were none.
      return null;
    }
  }

  @override
  Future<void> writeSession(SavedReviewSession session) =>
      _preferences.setString(_sessionKey, jsonEncode(session.toJson()));

  @override
  Future<String?> readWelcomeDay() => _preferences.getString(_welcomeKey);

  @override
  Future<void> writeWelcomeDay(String day) =>
      _preferences.setString(_welcomeKey, day);
}

/// Keeps everything in memory. Used in tests.
class InMemoryReviewLocalStore implements ReviewLocalStore {
  InMemoryReviewLocalStore({this.session, this.welcomeDay});

  SavedReviewSession? session;
  String? welcomeDay;

  @override
  Future<SavedReviewSession?> readSession() async => session;

  @override
  Future<void> writeSession(SavedReviewSession session) async {
    this.session = session;
  }

  @override
  Future<String?> readWelcomeDay() async => welcomeDay;

  @override
  Future<void> writeWelcomeDay(String day) async {
    welcomeDay = day;
  }
}
