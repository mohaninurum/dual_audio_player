import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/audio_provider.dart';
import '../screens/eq_screen.dart';

class DeckWidget extends ConsumerStatefulWidget {
  final int index;
  const DeckWidget({super.key, required this.index});

  @override
  ConsumerState<DeckWidget> createState() => _DeckWidgetState();
}

class _DeckWidgetState extends ConsumerState<DeckWidget> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
    _searchCtrl.addListener(() {
      final provider = widget.index == 1 ? deck1Provider : deck2Provider;
      ref.read(provider.notifier).setSearchQuery(_searchCtrl.text);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDeck1 = widget.index == 1;
    final deckProvider = isDeck1 ? deck1Provider : deck2Provider;
    final deckState = ref.watch(deckProvider);
    final audioFilesAsync = ref.watch(audioFilesProvider);

    final String title = isDeck1 ? 'DECK A' : 'DECK B';
    final String outputType = isDeck1 ? 'bluetooth' : 'speaker';
    final Color deckColor = isDeck1 ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.secondary;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: deckColor.withOpacity(0.5), width: 3),
        ),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [deckColor.withOpacity(0.2), Colors.transparent],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: deckColor,
                    letterSpacing: 2,
                    shadows: [Shadow(color: deckColor, blurRadius: 10)],
                  ),
                ),
                Row(
                  children: [
                    Icon(
                      isDeck1 ? Icons.bluetooth : Icons.speaker,
                      color: deckColor,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isDeck1 ? 'BLUETOOTH' : 'SPEAKER',
                      style: TextStyle(
                        color: deckColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
        // Now Playing
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => ref.read(deckProvider.notifier).togglePlayPause(deckState.selectedTrack, outputType),
                  child: Container(
                    height: 50,
                    width: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: deckState.isPlaying && !deckState.isPaused ? deckColor : Colors.transparent,
                      border: Border.all(color: deckColor, width: 2),
                      boxShadow: deckState.isPlaying && !deckState.isPaused ? [BoxShadow(color: deckColor.withOpacity(0.6), blurRadius: 12)] : [],
                    ),
                    child: Icon(
                      deckState.isPlaying && !deckState.isPaused ? Icons.pause : Icons.play_arrow,
                      color: deckState.isPlaying && !deckState.isPaused ? Colors.black : deckColor,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        deckState.selectedTrack?.name ?? 'NO TRACK SELECTED',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        deckState.selectedTrack?.artist ?? '---',
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Volume Control (Small slider)
                SizedBox(
                  width: 100,
                  height: 30,
                  child: Row(
                     children: [
                        Icon(Icons.volume_down, color: Colors.white54, size: 16),
                        Expanded(
                           child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 2,
                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                                overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
                                activeTrackColor: deckColor,
                                inactiveTrackColor: Colors.white24,
                                thumbColor: deckColor,
                              ),
                              child: Slider(
                                 value: deckState.volume,
                                 min: 0.0,
                                 max: 1.0,
                                 onChanged: (val) {
                                    ref.read(deckProvider.notifier).setVolume(val);
                                 },
                              ),
                           ),
                        ),
                     ],
                  ),
                ),
              ],
            ),
          ),
          
          // Progress Slider
          if (deckState.selectedTrack != null)
             Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                     Text(
                        _formatDuration(deckState.currentPositionMs),
                        style: TextStyle(color: deckColor, fontSize: 10, fontWeight: FontWeight.bold),
                     ),
                     Expanded(
                        child: SliderTheme(
                           data: SliderTheme.of(context).copyWith(
                             trackHeight: 2,
                             thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                             overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
                             activeTrackColor: deckColor,
                             inactiveTrackColor: Colors.white24,
                             thumbColor: deckColor,
                           ),
                           child: Slider(
                              value: deckState.currentPositionMs.toDouble().clamp(0, deckState.durationMs.toDouble() > 0 ? deckState.durationMs.toDouble() : 1),
                              min: 0,
                              max: deckState.durationMs.toDouble() > 0 ? deckState.durationMs.toDouble() : 1,
                              onChanged: (val) {
                                 ref.read(deckProvider.notifier).seekTo(val.toInt());
                              },
                           ),
                        ),
                     ),
                     Text(
                        _formatDuration(deckState.durationMs),
                        style: const TextStyle(color: Colors.white54, fontSize: 10),
                     ),
                  ],
                ),
             ),
          
          if (deckState.selectedTrack == null)
             const SizedBox(height: 12),
          
          // DJ FX Controls (Only available for Bluetooth Deck)
          if (isDeck1) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: deckState.isDjModeEnabled ? deckColor.withOpacity(0.2) : Colors.black12,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: deckState.isDjModeEnabled ? deckColor : Colors.white12,
                    width: 1,
                  ),
                  boxShadow: deckState.isDjModeEnabled ? [BoxShadow(color: deckColor.withOpacity(0.3), blurRadius: 8)] : [],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.graphic_eq,
                          color: deckState.isDjModeEnabled ? deckColor : Colors.white54,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'DJ BASS SYSTEM',
                          style: TextStyle(
                            color: deckState.isDjModeEnabled ? deckColor : Colors.white54,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.settings_input_component, color: deckColor, size: 20),
                          tooltip: 'Equalizer Settings',
                          onPressed: () {
                             Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => EqScreen(deckIndex: widget.index)
                             ));
                          },
                        ),
                        Switch(
                          value: deckState.isDjModeEnabled,
                          onChanged: (val) => ref.read(deckProvider.notifier).toggleDjMode(),
                          activeColor: deckColor,
                          activeTrackColor: deckColor.withOpacity(0.3),
                          inactiveThumbColor: Colors.grey,
                          inactiveTrackColor: Colors.black38,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 12),
          ],
          
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: SizedBox(
              height: 40,
              child: TextField(
                controller: _searchCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search tracks...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: const Icon(Icons.search, color: Colors.white54, size: 20),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, color: Colors.white54, size: 16),
                          onPressed: () {
                             _searchCtrl.clear();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.black26,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 8),
          
          // Song List
          Expanded(
            child: audioFilesAsync.when(
              data: (files) {
                 final query = deckState.searchQuery.toLowerCase();
                 final filteredFiles = query.isEmpty 
                    ? files 
                    : files.where((f) => 
                        f.name.toLowerCase().contains(query) || 
                        f.artist.toLowerCase().contains(query)).toList();

                 if (filteredFiles.isEmpty) {
                   return const Center(child: Text('No tracks found', style: TextStyle(color: Colors.white54)));
                 }

                 return ListView.builder(
                    itemCount: filteredFiles.length,
                    itemBuilder: (context, i) {
                      final item = filteredFiles[i];
                      final isSelected = deckState.selectedTrack?.path == item.path && deckState.selectedTrack?.uri == item.uri;
                      
                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
                        title: Text(
                          item.name,
                          style: TextStyle(
                            color: isSelected ? deckColor : Colors.white,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          item.artist,
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: isSelected && deckState.isPlaying
                            ? Icon(Icons.graphic_eq, color: deckColor, size: 20)
                            : null,
                        onTap: () => ref.read(deckProvider.notifier).playTrack(item, outputType),
                      );
                    },
                  );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Error: $err', style: const TextStyle(color: Colors.red))),
            ),
          ),
        ],
      ),
    );
  }
  
  String _formatDuration(int ms) {
    if (ms < 0) return '0:00';
    final duration = Duration(milliseconds: ms);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
