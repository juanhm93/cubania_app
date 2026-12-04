import 'dart:convert';
import 'dart:typed_data';

import 'package:cubania_app/core/network/api_exception.dart';
import 'package:cubania_app/features/auth/data/auth_repository.dart';
import 'package:cubania_app/features/auth/domain/student_identifier.dart';
import 'package:cubania_app/features/auth/domain/student_profile.dart';
import 'package:cubania_app/features/review/data/review_repository.dart';
import 'package:cubania_app/features/review/domain/review_quiz.dart';
import 'package:cubania_app/features/review/domain/review_session.dart';
import 'package:cubania_app/features/review/domain/review_song.dart';
import 'package:cubania_app/features/review/domain/review_today.dart';
import 'package:dio/dio.dart';

const sampleStudentJson = <String, dynamic>{
  'id': 42,
  'name': 'Ana María López',
  'email': 'ana@example.com',
  'dni': 'V-12345678',
  'phone': null,
  'birthday': '1995-03-14',
  'current_level': {
    'id': 3,
    'name': 'Básico 1',
    'slug': 'basico-1',
    'dance_type': {'id': 1, 'name': 'Salsa casino'},
  },
};

StudentProfile sampleStudent() => StudentProfile.fromJson(sampleStudentJson);

const sampleReviewLevelJson = <String, dynamic>{
  'id': 3,
  'name': 'Básico 1',
  'slug': 'basico-1',
  'review_duration_seconds': 1800,
};

const sampleFigureJson = <String, dynamic>{
  'id': 12,
  'level_id': 3,
  'level_name': 'Básico 1',
  'name': 'Dile que no',
  'description': 'La salida de la rueda.',
  'video_url': 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
  'youtube_video_id': 'dQw4w9WgXcQ',
};

/// A figure from an earlier level, without video.
const sampleEarlierFigureJson = <String, dynamic>{
  'id': 31,
  'level_id': 2,
  'level_name': 'Iniciación',
  'name': 'Enchufla',
  'description': null,
  'video_url': null,
  'youtube_video_id': null,
};

const sampleQuizQuestionJson = <String, dynamic>{
  'id': 7,
  'type': 'figure',
  'prompt': '¿Qué figura termina con la pareja de frente?',
  'options': [
    {'id': 70, 'description': 'Dile que no'},
    {'id': 71, 'description': 'Enchufla'},
    {'id': 72, 'description': 'Sombrero'},
  ],
};

const sampleSongJson = <String, dynamic>{
  'id': 5,
  'title': 'La vida es un carnaval',
  'artist': 'Celia Cruz',
  'audio': {
    'available': true,
    'format': 'mp3',
    'size_bytes': 13789485,
    'duration_seconds': 345,
    'version': 1,
  },
};

const sampleSongAudioUrlJson = <String, dynamic>{
  'url': 'https://r2.test/la-vida-es-un-carnaval.mp3?X-Amz-Signature=abc',
  'expires_at': '2026-10-25T15:00:00+00:00',
  'size_bytes': 13789485,
  'version': 1,
  'filename': 'la-vida-es-un-carnaval.mp3',
};

/// A figure with only its own MP4 in the bucket ("Canal 2"), no YouTube.
const sampleFileOnlyFigureJson = <String, dynamic>{
  'id': 44,
  'level_id': 3,
  'level_name': 'Básico 1',
  'name': 'Sombrero',
  'description': null,
  'video_url': null,
  'youtube_video_id': null,
  'video': {
    'available': true,
    'size_bytes': 48211234,
    'duration_seconds': 74,
    'version': 3,
  },
};

const sampleFigureVideoUrlJson = <String, dynamic>{
  'url': 'https://r2.test/level-contents/44/sombrero.mp4?X-Amz-Signature=abc',
  'expires_at': '2026-10-25T14:30:00+00:00',
  'size_bytes': 48211234,
  'version': 3,
  'filename': 'sombrero.mp4',
};

Map<String, dynamic> reviewSessionJson({
  int id = 9,
  String nextStep = 'select_figures',
  int remainingSeconds = 1500,
  bool expired = false,
  int answeredCount = 0,
  String? completedAt,
  List<Map<String, dynamic>> selectedFigures = const [],
  int figureOptionsCount = 4,
  int figureSelectionCount = 2,
  bool figureOptionsByLevel = false,
  String startedAt = '2026-10-25T14:00:00+00:00',
}) {
  return {
    'id': id,
    'level_id': 3,
    'started_at': startedAt,
    'expires_at': '2026-10-25T14:30:00+00:00',
    'duration_seconds': 1800,
    'remaining_seconds': remainingSeconds,
    'expired': expired,
    'completed_at': completedAt,
    'next_step': nextStep,
    'figure_options_count': figureOptionsCount,
    'figure_selection_count': figureSelectionCount,
    'figure_options_by_level': figureOptionsByLevel,
    'quiz_max': 5,
    'quiz_answered_count': answeredCount,
    'level': sampleReviewLevelJson,
    'selected_figures': selectedFigures,
  };
}

Map<String, dynamic> reviewStreakJson({int current = 3}) {
  return {
    'current_streak': current,
    'last_review_at': current == 0 ? null : '2026-10-24T22:10:00+00:00',
    'recent_days': [
      for (var day = 19; day <= 25; day++)
        {'date': '2026-10-$day', 'completed': day >= 25 - current && day < 25},
    ],
    'next_day_starts_at': '2026-10-26T04:00:00+00:00',
  };
}

Map<String, dynamic> reviewTodayJson({
  String status = 'available',
  Map<String, dynamic>? session,
  int streak = 3,
}) {
  return {
    'status': status,
    'level': sampleReviewLevelJson,
    'session': session,
    'streak': reviewStreakJson(current: streak),
  };
}

/// Answers Dio requests with canned JSON and records what was sent.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this._respond);

  final ({int status, Object? body}) Function(RequestOptions options) _respond;

  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = _respond(options);

    return ResponseBody.fromString(
      response.body == null ? '' : jsonEncode(response.body),
      response.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// In-memory stand-in for [AuthRepository].
class FakeAuthRepository extends AuthRepository {
  FakeAuthRepository() : super(Dio());

  StudentProfile? meResult;
  ApiException? meError;
  ApiException? requestCodeError;
  int logoutCalls = 0;
  ApiException? logoutError;

  @override
  Future<LoginCodeRequest> requestCode(StudentIdentifier identifier) async {
    if (requestCodeError != null) throw requestCodeError!;

    return const LoginCodeRequest(
      message: 'ok',
      codeLength: 6,
      expiresInMinutes: 10,
    );
  }

  @override
  Future<StudentProfile> fetchMe() async {
    if (meError != null) throw meError!;
    return meResult ?? sampleStudent();
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    if (logoutError != null) throw logoutError!;
  }
}

/// In-memory stand-in for [ReviewRepository]. Each call answers with the field
/// of the same name, or throws its `...Error`, and records what was sent.
class FakeReviewRepository extends ReviewRepository {
  FakeReviewRepository() : super(Dio());

  ReviewToday today = ReviewToday.fromJson(reviewTodayJson());
  ApiException? todayError;
  int todayCalls = 0;

  ReviewSession session = ReviewSession.fromJson(reviewSessionJson());
  ApiException? startError;

  /// What `GET /review/sessions/{id}` answers; [session] when null.
  ReviewSession? fetchedSession;
  ApiException? fetchSessionError;
  final List<int> fetchedSessionIds = [];

  List<ReviewFigure> figureOptions = [
    ReviewFigure.fromJson(sampleFigureJson),
    ReviewFigure.fromJson(sampleEarlierFigureJson),
    ReviewFigure.fromJson({...sampleFigureJson, 'id': 13, 'name': 'Sombrero'}),
  ];
  ApiException? figureOptionsError;
  List<int>? selectedFigureIds;
  ApiException? selectFiguresError;
  final List<int> viewedFigureIds = [];

  /// Answered in order by `fetchNextQuestion`; null (or running out) ends the quiz.
  List<QuizQuestion?> questions = [
    QuizQuestion.fromJson(sampleQuizQuestionJson),
  ];
  QuizAnswerResult answerResult = const QuizAnswerResult(
    isCorrect: true,
    correctOptionId: 70,
    answeredCount: 1,
    quizMax: 5,
  );
  ApiException? answerError;
  final List<int> answeredOptionIds = [];

  List<ReviewSong> songs = [ReviewSong.fromJson(sampleSongJson)];
  int songsCalls = 0;
  final List<({int songId, SongAudioPurpose purpose})> audioUrlRequests = [];

  /// `(sessionId, figureId)` of every MP4 URL asked for.
  final List<(int, int)> figureVideoUrlRequests = [];
  ApiException? figureVideoUrlError;
  ReviewStreak completedStreak = ReviewStreak.fromJson(
    reviewStreakJson(current: 4),
  );
  int completeCalls = 0;

  @override
  Future<ReviewToday> fetchToday() async {
    todayCalls++;
    if (todayError != null) throw todayError!;
    return today;
  }

  @override
  Future<ReviewSession> startSession() async {
    if (startError != null) throw startError!;
    return session;
  }

  @override
  Future<ReviewSession> fetchSession(int sessionId) async {
    fetchedSessionIds.add(sessionId);
    if (fetchSessionError != null) throw fetchSessionError!;
    return fetchedSession ?? session;
  }

  @override
  Future<List<ReviewFigure>> fetchFigureOptions(int sessionId) async {
    if (figureOptionsError != null) throw figureOptionsError!;
    return figureOptions;
  }

  @override
  Future<List<ReviewFigure>> selectFigures(
    int sessionId,
    List<int> figureIds,
  ) async {
    if (selectFiguresError != null) throw selectFiguresError!;
    selectedFigureIds = figureIds;
    return [
      for (final figure in figureOptions)
        if (figureIds.contains(figure.id)) figure,
    ];
  }

  @override
  Future<void> recordFigureView(int sessionId, int figureId) async {
    viewedFigureIds.add(figureId);
  }

  @override
  Future<QuizQuestion?> fetchNextQuestion(int sessionId) async {
    return questions.isEmpty ? null : questions.removeAt(0);
  }

  @override
  Future<QuizAnswerResult> answerQuestion({
    required int sessionId,
    required int questionId,
    required int optionId,
  }) async {
    answeredOptionIds.add(optionId);
    if (answerError != null) throw answerError!;
    return answerResult;
  }

  @override
  Future<List<ReviewSong>> fetchSongs(int sessionId) async {
    songsCalls++;
    return songs;
  }

  @override
  Future<ReviewSongAudioUrl> fetchSongAudioUrl(
    int songId, {
    SongAudioPurpose purpose = SongAudioPurpose.stream,
  }) async {
    audioUrlRequests.add((songId: songId, purpose: purpose));
    return ReviewSongAudioUrl.fromJson(sampleSongAudioUrlJson);
  }

  @override
  Future<FigureVideoUrl> fetchFigureVideoUrl(
    int sessionId,
    int figureId,
  ) async {
    figureVideoUrlRequests.add((sessionId, figureId));
    final error = figureVideoUrlError;
    if (error != null) throw error;

    return FigureVideoUrl.fromJson(sampleFigureVideoUrlJson);
  }

  @override
  Future<ReviewCompletion> completeSession(int sessionId) async {
    completeCalls++;
    return ReviewCompletion(
      session: ReviewSession.fromJson(
        reviewSessionJson(
          id: sessionId,
          nextStep: 'completed',
          completedAt: '2026-10-25T14:20:00+00:00',
        ),
      ),
      streak: completedStreak,
    );
  }
}
