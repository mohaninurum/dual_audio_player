import 'package:flutter/services.dart';
import '../../domain/entities/audio_file.dart';

class AudioLocalDataSource {
  final MethodChannel _platform = const MethodChannel('com.example.dual_audio_player/audio');

  Future<void> requestPermissions() async {
    try {
      await _platform.invokeMethod('requestPermissions');
    } on PlatformException catch (e) {
      throw Exception("Permission error: ${e.message}");
    }
  }

  Future<List<AudioFile>> getAudioFiles() async {
    try {
      final List<dynamic> files = await _platform.invokeMethod('getAudioFiles');
      return files
          .map((file) => AudioFile.fromMap(Map<String, dynamic>.from(file)))
          .toList();
    } on PlatformException catch (e) {
      throw Exception("Fetch error: ${e.message}");
    }
  }

  Future<void> play(int playerIndex, String url, String outputType) async {
    try {
      await _platform.invokeMethod('play', {
        'index': playerIndex,
        'url': url,
        'output': outputType,
      });
    } on PlatformException catch (e) {
      throw Exception("Play error: ${e.message}");
    }
  }

  Future<void> stop(int playerIndex) async {
    try {
      await _platform.invokeMethod('stop', {'index': playerIndex});
    } on PlatformException catch (e) {
      throw Exception("Stop error: ${e.message}");
    }
  }

  Future<void> setDjMode(int playerIndex, bool enabled) async {
    try {
      await _platform.invokeMethod('setDjMode', {
        'index': playerIndex,
        'enabled': enabled,
      });
    } on PlatformException catch (e) {
      throw Exception("Set DJ Mode error: ${e.message}");
    }
  }
}
