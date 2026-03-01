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

  Future<void> pause(int playerIndex) async {
    try {
      await _platform.invokeMethod('pause', {'index': playerIndex});
    } on PlatformException catch (e) {
      throw Exception("Pause error: ${e.message}");
    }
  }

  Future<void> resume(int playerIndex) async {
    try {
      await _platform.invokeMethod('resume', {'index': playerIndex});
    } on PlatformException catch (e) {
      throw Exception("Resume error: ${e.message}");
    }
  }

  Future<void> seekTo(int playerIndex, int positionMs) async {
    try {
      await _platform.invokeMethod('seekTo', {'index': playerIndex, 'position': positionMs});
    } on PlatformException catch (e) {
      throw Exception("Seek error: ${e.message}");
    }
  }

  Future<int> getPosition(int playerIndex) async {
    try {
      final pos = await _platform.invokeMethod('getPosition', {'index': playerIndex});
      return pos as int? ?? 0;
    } on PlatformException catch (e) {
      return 0;
    }
  }

  Future<int> getDuration(int playerIndex) async {
    try {
      final duration = await _platform.invokeMethod('getDuration', {'index': playerIndex});
      return duration as int? ?? 0;
    } on PlatformException catch (e) {
      return 0;
    }
  }

  Future<void> setVolume(int playerIndex, double volume) async {
    try {
      await _platform.invokeMethod('setVolume', {'index': playerIndex, 'volume': volume});
    } on PlatformException catch (e) {
      throw Exception("Set volume error: ${e.message}");
    }
  }

  Future<Map<String, dynamic>> getEqBands(int playerIndex) async {
    try {
      final result = await _platform.invokeMethod('getEqBands', {'index': playerIndex});
      return result != null ? Map<String, dynamic>.from(result) : {};
    } on PlatformException catch (e) {
      return {};
    }
  }

  Future<void> setEqBandLevel(int playerIndex, int bandIndex, int level) async {
    try {
      await _platform.invokeMethod('setEqBandLevel', {
        'index': playerIndex,
        'bandIndex': bandIndex,
        'level': level,
      });
    } on PlatformException catch (e) {
      throw Exception("Set EQ band error: ${e.message}");
    }
  }

  Future<void> setBassBoostMode(int playerIndex, String mode) async {
    try {
      await _platform.invokeMethod('setBassBoostMode', {
        'index': playerIndex,
        'mode': mode,
      });
    } on PlatformException catch (e) {
      throw Exception("Set Bass Boost error: ${e.message}");
    }
  }
}
