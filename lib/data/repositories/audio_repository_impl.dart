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
}
