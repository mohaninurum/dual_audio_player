import '../../domain/entities/audio_file.dart';
import '../../domain/repositories/audio_repository.dart';
import '../datasources/audio_local_data_source.dart';

class AudioRepositoryImpl implements AudioRepository {
  final AudioLocalDataSource localDataSource;

  AudioRepositoryImpl({required this.localDataSource});

  @override
  Future<void> requestPermissions() async {
    await localDataSource.requestPermissions();
  }

  @override
  Future<List<AudioFile>> getAudioFiles() async {
    return await localDataSource.getAudioFiles();
  }

  @override
  Future<void> play({required int playerIndex, required String url, required String outputType}) async {
    await localDataSource.play(playerIndex, url, outputType);
  }

  @override
  Future<void> stop({required int playerIndex}) async {
    await localDataSource.stop(playerIndex);
  }

  @override
  Future<void> setDjMode({required int playerIndex, required bool enabled}) async {
    await localDataSource.setDjMode(playerIndex, enabled);
  }

  @override
  Future<void> pause({required int playerIndex}) async {
    await localDataSource.pause(playerIndex);
  }

  @override
  Future<void> resume({required int playerIndex}) async {
    await localDataSource.resume(playerIndex);
  }

  @override
  Future<void> seekTo({required int playerIndex, required int positionMs}) async {
    await localDataSource.seekTo(playerIndex, positionMs);
  }

  @override
  Future<int> getPosition({required int playerIndex}) async {
    return await localDataSource.getPosition(playerIndex);
  }

  @override
  Future<int> getDuration({required int playerIndex}) async {
    return await localDataSource.getDuration(playerIndex);
  }

  @override
  Future<void> setVolume({required int playerIndex, required double volume}) async {
    await localDataSource.setVolume(playerIndex, volume);
  }

  @override
  Future<Map<String, dynamic>> getEqBands({required int playerIndex}) async {
    return await localDataSource.getEqBands(playerIndex);
  }

  @override
  Future<void> setEqBandLevel({required int playerIndex, required int bandIndex, required int level}) async {
    await localDataSource.setEqBandLevel(playerIndex, bandIndex, level);
  }

  @override
  Future<void> setBassBoostMode({required int playerIndex, required String mode}) async {
    await localDataSource.setBassBoostMode(playerIndex, mode);
  }
}
