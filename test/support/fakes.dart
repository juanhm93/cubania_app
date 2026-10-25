import 'dart:convert';
import 'dart:typed_data';

import 'package:cubania_app/core/network/api_exception.dart';
import 'package:cubania_app/features/auth/data/auth_repository.dart';
import 'package:cubania_app/features/auth/domain/student_identifier.dart';
import 'package:cubania_app/features/auth/domain/student_profile.dart';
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
  'audio_or_link_url': 'https://open.spotify.com/track/abc',
};

Map<String, dynamic> reviewSessionJson({
  int id = 9,
  String nextStep = 'select_figures',
  int remainingSeconds = 1500,
  bool expired = false,
  int answeredCount = 0,
  String? completedAt,
  List<Map<String, dynamic>> selectedFigures = const [],
}) {
  return {
    'id': id,
    'level_id': 3,
    'started_at': '2026-10-25T14:00:00+00:00',
    'expires_at': '2026-10-25T14:30:00+00:00',
    'duration_seconds': 1800,
    'remaining_seconds': remainingSeconds,
    'expired': expired,
    'completed_at': completedAt,
    'next_step': nextStep,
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
