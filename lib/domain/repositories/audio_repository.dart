import '../entities/audio_file.dart';

abstract class AudioRepository {
  Future<void> requestPermissions();
  Future<List<AudioFile>> getAudioFiles();
  Future<void> play({required int playerIndex, required String url, required String outputType});
  Future<void> pause({required int playerIndex});
  Future<void> resume({required int playerIndex});
  Future<void> stop({required int playerIndex});
  Future<void> seekTo({required int playerIndex, required int positionMs});
  Future<int> getPosition({required int playerIndex});
  Future<int> getDuration({required int playerIndex});
  Future<void> setVolume({required int playerIndex, required double volume});
  
  // EQ features
  Future<void> setDjMode({required int playerIndex, required bool enabled});
  Future<Map<String, dynamic>> getEqBands({required int playerIndex});
  Future<void> setEqBandLevel({required int playerIndex, required int bandIndex, required int level});
  Future<void> setBassBoostMode({required int playerIndex, required String mode});
}
