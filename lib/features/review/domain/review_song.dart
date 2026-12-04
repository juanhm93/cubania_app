/// A song recommended to practice at home, played inside the app.
class ReviewSong {
  const ReviewSong({
    required this.id,
    required this.title,
    required this.audio,
    this.artist,
  });

  factory ReviewSong.fromJson(Map<String, dynamic> json) {
    final audio = json['audio'] as Map<String, dynamic>?;

    return ReviewSong(
      id: json['id'] as int,
      title: json['title'] as String,
      artist: json['artist'] as String?,
      audio: audio == null
          ? ReviewSongAudio.unavailable
          : ReviewSongAudio.fromJson(audio),
    );
  }

  final int id;
  final String title;
  final String? artist;

  /// What the server knows about the audio file. Its URL is not here: it is
  /// signed, expires, and is asked for only when the student presses play.
  final ReviewSongAudio audio;
}

/// The audio file of a [ReviewSong].
class ReviewSongAudio {
  const ReviewSongAudio({
    required this.available,
    this.format,
    this.sizeBytes,
    this.durationSeconds,
    this.version,
  });

  factory ReviewSongAudio.fromJson(Map<String, dynamic> json) {
    return ReviewSongAudio(
      available: json['available'] as bool? ?? false,
      format: json['format'] as String?,
      sizeBytes: json['size_bytes'] as int?,
      durationSeconds: json['duration_seconds'] as int?,
      version: json['version'] as int?,
    );
  }

  static const unavailable = ReviewSongAudio(available: false);

  final bool available;

  /// `mp3`, `wav`…
  final String? format;
  final int? sizeBytes;
  final int? durationSeconds;
  final int? version;

  Duration? get duration =>
      durationSeconds == null ? null : Duration(seconds: durationSeconds!);
}

/// A signed, temporary URL to play a song's audio.
class ReviewSongAudioUrl {
  const ReviewSongAudioUrl({
    required this.url,
    required this.expiresAt,
    this.filename,
  });

  factory ReviewSongAudioUrl.fromJson(Map<String, dynamic> json) {
    return ReviewSongAudioUrl(
      url: json['url'] as String,
      expiresAt: DateTime.parse(json['expires_at'] as String),
      filename: json['filename'] as String?,
    );
  }

  final String url;
  final DateTime expiresAt;
  final String? filename;

  /// True when the URL expires within [margin], so it is not worth using.
  bool expiresSoon({Duration margin = const Duration(minutes: 1)}) =>
      DateTime.now().add(margin).isAfter(expiresAt);
}
