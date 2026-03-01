import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/audio_file.dart';
import '../../domain/repositories/audio_repository.dart';
import '../../data/datasources/audio_local_data_source.dart';
import '../../data/repositories/audio_repository_impl.dart';

final audioRepositoryProvider = Provider<AudioRepository>((ref) {
  return AudioRepositoryImpl(localDataSource: AudioLocalDataSource());
});

final audioFilesProvider = FutureProvider<List<AudioFile>>((ref) async {
  final repository = ref.read(audioRepositoryProvider);
  await repository.requestPermissions();
  return repository.getAudioFiles();
});

class DeckState {
  final bool isPlaying;
  final bool isPaused;
  final AudioFile? selectedTrack;
  final String searchQuery;
  final bool isDjModeEnabled;
  final int currentPositionMs;
  final int durationMs;
  final double volume;
  final String bassBoostMode; // "off", "deep", "enhanced"

  DeckState({
    this.isPlaying = false,
    this.isPaused = false,
    this.selectedTrack,
    this.searchQuery = '',
    this.isDjModeEnabled = false,
    this.currentPositionMs = 0,
    this.durationMs = 0,
    this.volume = 1.0,
    this.bassBoostMode = 'off',
  });

  DeckState copyWith({
    bool? isPlaying,
    bool? isPaused,
    AudioFile? selectedTrack,
    String? searchQuery,
    bool? isDjModeEnabled,
    int? currentPositionMs,
    int? durationMs,
    double? volume,
    String? bassBoostMode,
  }) {
    return DeckState(
      isPlaying: isPlaying ?? this.isPlaying,
      isPaused: isPaused ?? this.isPaused,
      selectedTrack: selectedTrack ?? this.selectedTrack,
      searchQuery: searchQuery ?? this.searchQuery,
      isDjModeEnabled: isDjModeEnabled ?? this.isDjModeEnabled,
      currentPositionMs: currentPositionMs ?? this.currentPositionMs,
      durationMs: durationMs ?? this.durationMs,
      volume: volume ?? this.volume,
      bassBoostMode: bassBoostMode ?? this.bassBoostMode,
    );
  }
}

class DeckNotifier extends Notifier<DeckState> {
  final int playerIndex;
  Timer? _positionTimer;

  DeckNotifier(this.playerIndex);

  @override
  DeckState build() {
    ref.onDispose(() {
      _positionTimer?.cancel();
    });
    return DeckState();
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<void> toggleDjMode() async {
    final repository = ref.read(audioRepositoryProvider);
    final newState = !state.isDjModeEnabled;
    await repository.setDjMode(playerIndex: playerIndex, enabled: newState);
    state = state.copyWith(isDjModeEnabled: newState);
  }
  
  Future<void> setBassBoostMode(String mode) async {
    final repository = ref.read(audioRepositoryProvider);
    await repository.setBassBoostMode(playerIndex: playerIndex, mode: mode);
    state = state.copyWith(bassBoostMode: mode);
  }

  Future<void> togglePlayPause(AudioFile? track, String outputType) async {
    final repository = ref.read(audioRepositoryProvider);
    final currentTrack = track ?? state.selectedTrack;

    if (currentTrack == null) return;

    final url = currentTrack.uri ?? currentTrack.path;

    if (state.isPlaying && !state.isPaused) {
      await repository.pause(playerIndex: playerIndex);
      state = state.copyWith(isPaused: true);
    } else if (state.isPlaying && state.isPaused) {
      await repository.resume(playerIndex: playerIndex);
      state = state.copyWith(isPaused: false);
    } else {
      await _startPlayback(repository, url, outputType, currentTrack);
    }
  }

  Future<void> playTrack(AudioFile track, String outputType) async {
    final repository = ref.read(audioRepositoryProvider);
    final url = track.uri ?? track.path;
    
    if (state.isPlaying) {
      await repository.stop(playerIndex: playerIndex);
      _positionTimer?.cancel();
    }
    
    await _startPlayback(repository, url, outputType, track);
  }
  
  Future<void> _startPlayback(AudioRepository repository, String url, String outputType, AudioFile track) async {
    await repository.play(playerIndex: playerIndex, url: url, outputType: outputType);
    
    // Apply current volume
    await repository.setVolume(playerIndex: playerIndex, volume: state.volume);
    
    // Apply DJ Mode / Bass Boost settings if available
    await repository.setDjMode(playerIndex: playerIndex, enabled: state.isDjModeEnabled);
    await repository.setBassBoostMode(playerIndex: playerIndex, mode: state.bassBoostMode);
    
    // Get duration initially
    final duration = await repository.getDuration(playerIndex: playerIndex);
    
    state = state.copyWith(
       isPlaying: true, 
       isPaused: false, 
       selectedTrack: track,
       durationMs: duration,
       currentPositionMs: 0
    );
    
    _startPositionTimer(repository);
  }

  void _startPositionTimer(AudioRepository repository) {
    _positionTimer?.cancel();
    _positionTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) async {
      if (state.isPlaying && !state.isPaused) {
        final pos = await repository.getPosition(playerIndex: playerIndex);
        final dur = await repository.getDuration(playerIndex: playerIndex);
        
        // Auto-stop if reached end roughly
        if (dur > 0 && pos >= dur - 100) {
           stop();
        } else {
           state = state.copyWith(currentPositionMs: pos, durationMs: dur > 0 ? dur : state.durationMs);
        }
      }
    });
  }
  
  Future<void> seekTo(int positionMs) async {
    final repository = ref.read(audioRepositoryProvider);
    await repository.seekTo(playerIndex: playerIndex, positionMs: positionMs);
    state = state.copyWith(currentPositionMs: positionMs);
  }
  
  Future<void> setVolume(double volume) async {
    final repository = ref.read(audioRepositoryProvider);
    await repository.setVolume(playerIndex: playerIndex, volume: volume);
    state = state.copyWith(volume: volume);
  }

  void stop() {
     final repository = ref.read(audioRepositoryProvider);
     repository.stop(playerIndex: playerIndex);
     _positionTimer?.cancel();
     state = state.copyWith(isPlaying: false, isPaused: false, currentPositionMs: 0);
  }
}

final deck1Provider = NotifierProvider<DeckNotifier, DeckState>(() => DeckNotifier(1));
final deck2Provider = NotifierProvider<DeckNotifier, DeckState>(() => DeckNotifier(2));
