class AudioFile {
  final String name;
  final String artist;
  final String path;
  final String? uri;

  const AudioFile({
    required this.name,
    required this.artist,
    required this.path,
    this.uri,
  });

  factory AudioFile.fromMap(Map<String, dynamic> map) {
    return AudioFile(
      name: map['name'] ?? 'Unknown',
      artist: map['artist'] ?? 'Unknown Artist',
      path: map['path'] ?? '',
      uri: map['uri'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'artist': artist,
      'path': path,
      'uri': uri,
    };
  }
}
