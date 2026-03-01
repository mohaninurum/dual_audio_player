import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/audio_provider.dart';

class EqScreen extends ConsumerStatefulWidget {
  final int deckIndex;

  const EqScreen({super.key, required this.deckIndex});

  @override
  ConsumerState<EqScreen> createState() => _EqScreenState();
}

class _EqScreenState extends ConsumerState<EqScreen> {
  List<Map<String, dynamic>> _bands = [];
  int _minLevel = -1500;
  int _maxLevel = 1500;
  bool _isLoading = true;

  late dynamic _deckProvider;

  @override
  void initState() {
    super.initState();
    _deckProvider = widget.deckIndex == 1 ? deck1Provider : deck2Provider;
    _loadEqBands();
  }

  Future<void> _loadEqBands() async {
    try {
      final repository = ref.read(audioRepositoryProvider);
      final eqData = await repository.getEqBands(playerIndex: widget.deckIndex);

      if (eqData.isNotEmpty && eqData.containsKey('bands')) {
        setState(() {
          _bands = List<Map<String, dynamic>>.from(eqData['bands']);
          _minLevel = eqData['minLevel'] ?? -1500;
          _maxLevel = eqData['maxLevel'] ?? 1500;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
         setState(() {
            _isLoading = false;
         });
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to load EQ data. Device might not support it.')));
      }
    }
  }

  void _onBandLevelChanged(int bandIndex, double newLevel) {
     final repository = ref.read(audioRepositoryProvider);
     repository.setEqBandLevel(playerIndex: widget.deckIndex, bandIndex: bandIndex, level: newLevel.toInt());
     
     setState(() {
       _bands[bandIndex]['level'] = newLevel.toInt();
     });
  }

  @override
  Widget build(BuildContext context) {
    final deckState = ref.watch(_deckProvider);
    final String title = widget.deckIndex == 1 ? 'DECK A - EQ' : 'DECK B - EQ';
    final Color deckColor = widget.deckIndex == 1 ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.secondary;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(title, style: TextStyle(color: deckColor, fontWeight: FontWeight.bold, letterSpacing: 2)),
        backgroundColor: Colors.grey[900],
        iconTheme: IconThemeData(color: deckColor),
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.grey[900]!, Colors.black],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // DJ System Bass Options
              Text('DJ BASS ENHANCEMENT', style: TextStyle(color: Colors.white70, fontSize: 14, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                children: [
                   _buildBassChip('OFF', 'off', deckState.bassBoostMode == 'off', deckColor),
                   _buildBassChip('DEEP BASS', 'deep', deckState.bassBoostMode == 'deep', deckColor),
                   _buildBassChip('ENHANCED BASS', 'enhanced', deckState.bassBoostMode == 'enhanced', deckColor),
                ],
              ),
              const SizedBox(height: 32),
              
              // Equalizer Bands
              Text('FREQUENCY EQUALIZER', style: TextStyle(color: Colors.white70, fontSize: 14, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              Expanded(
                child: _isLoading 
                    ? Center(child: CircularProgressIndicator(color: deckColor))
                    : _bands.isEmpty
                        ? const Center(child: Text('Equalizer not supported on this device', style: TextStyle(color: Colors.white54)))
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: _bands.map((band) {
                              return _buildEqSlider(band, deckColor);
                            }).toList(),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildBassChip(String label, String mode, bool isSelected, Color deckColor) {
    return ActionChip(
      backgroundColor: isSelected ? deckColor.withOpacity(0.2) : Colors.black26,
      side: BorderSide(color: isSelected ? deckColor : Colors.white24, width: isSelected ? 2 : 1),
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? deckColor : Colors.white54,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      onPressed: () {
         ref.read(_deckProvider.notifier).setBassBoostMode(mode);
      },
    );
  }
  
  Widget _buildEqSlider(Map<String, dynamic> band, Color deckColor) {
     final int freqHz = band['centerFrequency'] as int;
     final int currentLevel = band['level'] as int;
     final int index = band['index'] as int;
     
     // Format frequency nicely
     String freqLabel = freqHz >= 1000 ? '${(freqHz / 1000).toStringAsFixed(1)}K' : '$freqHz';
     freqLabel = freqLabel.replaceAll('.0', '');
     
     return Column(
       children: [
         Text(
           '${(currentLevel / 100).toStringAsFixed(1)} dB',
           style: const TextStyle(color: Colors.white54, fontSize: 10),
         ),
         const SizedBox(height: 8),
         Expanded(
           child: RotatedBox(
             quarterTurns: 3,
             child: SliderTheme(
               data: SliderTheme.of(context).copyWith(
                 trackHeight: 4,
                 activeTrackColor: deckColor,
                 inactiveTrackColor: Colors.white12,
                 thumbColor: deckColor,
                 overlayColor: deckColor.withOpacity(0.2),
                 thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
               ),
               child: Slider(
                 value: currentLevel.toDouble(),
                 min: _minLevel.toDouble(),
                 max: _maxLevel.toDouble(),
                 onChanged: (val) {
                    setState(() { _bands[index]['level'] = val.toInt(); });
                 },
                 onChangeEnd: (val) {
                    _onBandLevelChanged(index, val);
                 },
               ),
             ),
           ),
         ),
         const SizedBox(height: 12),
         Text(
           freqLabel,
           style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
         ),
       ],
     );
  }
}
