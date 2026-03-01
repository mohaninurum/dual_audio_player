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
  final AudioFile? selectedTrack;
  final String searchQuery;
  final bool isDjModeEnabled;

  DeckState({
    this.isPlaying = false,
    this.selectedTrack,
    this.searchQuery = '',
    this.isDjModeEnabled = false,
  });

  DeckState copyWith({
    bool? isPlaying,
    AudioFile? selectedTrack,
    String? searchQuery,
    bool? isDjModeEnabled,
  }) {
    return DeckState(
      isPlaying: isPlaying ?? this.isPlaying,
      selectedTrack: selectedTrack ?? this.selectedTrack,
      searchQuery: searchQuery ?? this.searchQuery,
      isDjModeEnabled: isDjModeEnabled ?? this.isDjModeEnabled,
    );
  }
}

class DeckNotifier extends Notifier<DeckState> {
  final int playerIndex;

  DeckNotifier(this.playerIndex);

  @override
  DeckState build() {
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

  Future<void> togglePlayPause(AudioFile? track, String outputType) async {
    final repository = ref.read(audioRepositoryProvider);
    final currentTrack = track ?? state.selectedTrack;

    if (currentTrack == null) return;

    final url = currentTrack.uri ?? currentTrack.path;

    if (state.isPlaying) {
      await repository.stop(playerIndex: playerIndex);
      state = state.copyWith(isPlaying: false);
    } else {
      await repository.play(playerIndex: playerIndex, url: url, outputType: outputType);
      state = state.copyWith(isPlaying: true, selectedTrack: currentTrack);
    }
  }

  Future<void> playTrack(AudioFile track, String outputType) async {
    final repository = ref.read(audioRepositoryProvider);
    final url = track.uri ?? track.path;
    
    if (state.isPlaying) {
      await repository.stop(playerIndex: playerIndex);
    }
    await repository.play(playerIndex: playerIndex, url: url, outputType: outputType);
    state = state.copyWith(isPlaying: true, selectedTrack: track);
  }
  
  void stop() {
     final repository = ref.read(audioRepositoryProvider);
     repository.stop(playerIndex: playerIndex);
     state = state.copyWith(isPlaying: false);
  }
}

final deck1Provider = NotifierProvider<DeckNotifier, DeckState>(() => DeckNotifier(1));
final deck2Provider = NotifierProvider<DeckNotifier, DeckState>(() => DeckNotifier(2));
