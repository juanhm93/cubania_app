/// A song recommended to practice at home.
class ReviewSong {
  const ReviewSong({
    required this.id,
    required this.title,
    required this.artist,
    required this.url,
  });

  factory ReviewSong.fromJson(Map<String, dynamic> json) {
    return ReviewSong(
      id: json['id'] as int,
      title: json['title'] as String,
      artist: json['artist'] as String,
      url: json['audio_or_link_url'] as String,
    );
  }

  final int id;
  final String title;
  final String artist;

  /// Opens outside the app (Spotify, YouTube…).
  final String url;
}
