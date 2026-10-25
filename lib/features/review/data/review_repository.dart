import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../domain/review_quiz.dart';
import '../domain/review_session.dart';
import '../domain/review_song.dart';
import '../domain/review_today.dart';

/// A finished session plus the streak it counted towards.
class ReviewCompletion {
  const ReviewCompletion({required this.session, required this.streak});

  final ReviewSession session;
  final ReviewStreak streak;
}

/// Calls to the review endpoints of the API v1 (`/review/*`).
///
/// Every method throws [ApiException] on failure. The timed steps (figures and
/// quiz) answer 410 once the session's time ran out.
class ReviewRepository {
  ReviewRepository(this._dio);

  final Dio _dio;

  Future<ReviewToday> fetchToday() async {
    final body = await _get('/review/today');

    return ReviewToday.fromJson(body['data'] as Map<String, dynamic>);
  }

  /// Starts today's session, or returns the one already in progress.
  ///
  /// Answers 409 with `locked: true` when today's review was already used.
  Future<ReviewSession> startSession() async {
    final body = await _post('/review/sessions');

    return ReviewSession.fromJson(body['data'] as Map<String, dynamic>);
  }

  /// Up to four figures to choose from; empty when the level has none yet.
  Future<List<ReviewFigure>> fetchFigureOptions(int sessionId) async {
    final body = await _get('/review/sessions/$sessionId/figure-options');

    return _figures(body);
  }

  Future<List<ReviewFigure>> selectFigures(
    int sessionId,
    List<int> figureIds,
  ) async {
    final body = await _post('/review/sessions/$sessionId/figures', {
      'level_content_ids': figureIds,
    });

    return _figures(body);
  }

  Future<void> recordFigureView(int sessionId, int figureId) async {
    try {
      await _dio.post<void>(
        '/review/sessions/$sessionId/figures/$figureId/view',
      );
    } on DioException catch (exception) {
      throw ApiException.fromDioException(exception);
    }
  }

  /// The next question, or null when the quiz of this session is over.
  Future<QuizQuestion?> fetchNextQuestion(int sessionId) async {
    final body = await _get('/review/sessions/$sessionId/quiz/next');
    final data = body['data'] as Map<String, dynamic>?;

    return data == null ? null : QuizQuestion.fromJson(data);
  }

  Future<QuizAnswerResult> answerQuestion({
    required int sessionId,
    required int questionId,
    required int optionId,
  }) async {
    final body = await _post(
      '/review/sessions/$sessionId/quiz/$questionId/answer',
      {'quiz_option_id': optionId},
    );

    return QuizAnswerResult.fromJson(body['data'] as Map<String, dynamic>);
  }

  /// Up to three songs. Works even after the session's time ran out.
  Future<List<ReviewSong>> fetchSongs(int sessionId) async {
    final body = await _get('/review/sessions/$sessionId/songs');
    final songs = body['data'] as List<dynamic>;

    return [
      for (final song in songs)
        ReviewSong.fromJson(song as Map<String, dynamic>),
    ];
  }

  /// Counts the day in the streak. Allowed after the time ran out, as long as
  /// the student chose their figures.
  Future<ReviewCompletion> completeSession(int sessionId) async {
    final body = await _post('/review/sessions/$sessionId/complete');
    final data = body['data'] as Map<String, dynamic>;

    return ReviewCompletion(
      session: ReviewSession.fromJson(data['session'] as Map<String, dynamic>),
      streak: ReviewStreak.fromJson(data['streak'] as Map<String, dynamic>),
    );
  }

  List<ReviewFigure> _figures(Map<String, dynamic> body) {
    final figures = body['data'] as List<dynamic>;

    return [
      for (final figure in figures)
        ReviewFigure.fromJson(figure as Map<String, dynamic>),
    ];
  }

  Future<Map<String, dynamic>> _get(String path) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(path);

      return response.data!;
    } on DioException catch (exception) {
      throw ApiException.fromDioException(exception);
    }
  }

  Future<Map<String, dynamic>> _post(
    String path, [
    Map<String, dynamic>? payload,
  ]) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: payload,
      );

      return response.data!;
    } on DioException catch (exception) {
      throw ApiException.fromDioException(exception);
    }
  }
}
