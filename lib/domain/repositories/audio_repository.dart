import '../entities/audio_file.dart';

abstract class AudioRepository {
  Future<void> requestPermissions();
  Future<List<AudioFile>> getAudioFiles();
  Future<void> play({required int playerIndex, required String url, required String outputType});
  Future<void> stop({required int playerIndex});
  Future<void> setDjMode({required int playerIndex, required bool enabled});
}
