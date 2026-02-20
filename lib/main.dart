import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dual Audio Player',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const DualAudioScreen(),
    );
  }
}

class DualAudioScreen extends StatefulWidget {
  const DualAudioScreen({super.key});

  @override
  State<DualAudioScreen> createState() => _DualAudioScreenState();
}

class _DualAudioScreenState extends State<DualAudioScreen> {
  static const platform = MethodChannel('com.example.dual_audio_player/audio');

  bool _isPlaying1 = false;
  bool _isPlaying2 = false;

  List<dynamic> _audioFiles = [];
  Map<String, dynamic>? _selectedAudio1;
  Map<String, dynamic>? _selectedAudio2;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    await _requestPermissions();
    await _fetchAudioFiles();
  }

  @override
  void dispose() {
    platform.invokeMethod('stop', {'index': 1});
    platform.invokeMethod('stop', {'index': 2});
    super.dispose();
  }

  Future<void> _requestPermissions() async {
    try {
      await platform.invokeMethod('requestPermissions');
    } on PlatformException catch (e) {
      debugPrint("Permission error: ${e.message}");
    }
  }

  Future<void> _fetchAudioFiles() async {
    try {
      final List<dynamic> files = await platform.invokeMethod('getAudioFiles');
      setState(() {
        _audioFiles = files;
        if (_audioFiles.isNotEmpty) {
          _selectedAudio1 = Map<String, dynamic>.from(_audioFiles[0]);
          if (_audioFiles.length > 1) {
            _selectedAudio2 = Map<String, dynamic>.from(_audioFiles[1]);
          } else {
            _selectedAudio2 = Map<String, dynamic>.from(_audioFiles[0]);
          }
        }
      });
    } on PlatformException catch (e) {
      debugPrint("Fetch error: ${e.message}");
    }
  }

  Future<void> _toggleAudio(int playerIndex, Map<String, dynamic>? audio, String outputType) async {
    if (audio == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select an audio file first")),
      );
      return;
    }

    final String url = audio['uri'] ?? audio['path'];

    try {
      if (playerIndex == 1) {
        if (_isPlaying1) {
          await platform.invokeMethod('stop', {'index': 1});
          setState(() => _isPlaying1 = false);
        } else {
          await platform.invokeMethod('play', {
            'index': 1,
            'url': url,
            'output': outputType,
          });
          setState(() => _isPlaying1 = true);
        }
      } else {
        if (_isPlaying2) {
          await platform.invokeMethod('stop', {'index': 2});
          setState(() => _isPlaying2 = false);
        } else {
          await platform.invokeMethod('play', {
            'index': 2,
            'url': url,
            'output': outputType,
          });
          setState(() => _isPlaying2 = true);
        }
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${e.message}")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dual Audio Player'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchAudioFiles,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPlayerCard(
              index: 1,
              title: 'Audio 1 (Bluetooth)',
              subtitle: 'Routes to Bluetooth A2DP',
              isPlaying: _isPlaying1,
              selectedAudio: _selectedAudio1,
              onChanged: (val) => setState(() => _selectedAudio1 = val),
              onToggle: () => _toggleAudio(1, _selectedAudio1, 'bluetooth'),
            ),
            const SizedBox(height: 20),
            _buildPlayerCard(
              index: 2,
              title: 'Audio 2 (Phone Speaker)',
              subtitle: 'Routes to Internal Speaker',
              isPlaying: _isPlaying2,
              selectedAudio: _selectedAudio2,
              onChanged: (val) => setState(() => _selectedAudio2 = val),
              onToggle: () => _toggleAudio(2, _selectedAudio2, 'speaker'),
            ),
            const SizedBox(height: 20),
            const Text(
              'Available Audio Files:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Expanded(
              child: _audioFiles.isEmpty
                  ? const Center(child: Text('No audio files found or permission denied'))
                  : ListView.builder(
                      itemCount: _audioFiles.length,
                      itemBuilder: (context, index) {
                        final item = Map<String, dynamic>.from(_audioFiles[index]);
                        return ListTile(
                          title: Text(item['name'] ?? 'Unknown'),
                          subtitle: Text(item['artist'] ?? 'Unknown Artist'),
                          onTap: () {
                            // Quick select for Player 1
                            setState(() => _selectedAudio1 = item);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Selected for Player 1: ${item['name']}")),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerCard({
    required int index,
    required String title,
    required String subtitle,
    required bool isPlaying,
    required Map<String, dynamic>? selectedAudio,
    required ValueChanged<Map<String, dynamic>?> onChanged,
    required VoidCallback onToggle,
  }) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 8),
            DropdownButton<Map<String, dynamic>>(
              isExpanded: true,
              value: selectedAudio,
              hint: const Text("Select Audio"),
              items: _audioFiles.map((dynamic file) {
                final item = Map<String, dynamic>.from(file);
                return DropdownMenuItem<Map<String, dynamic>>(
                  value: item,
                  child: Text(item['name'] ?? 'Unknown', overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: isPlaying ? null : onChanged,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                icon: Icon(isPlaying ? Icons.stop : Icons.play_arrow),
                label: Text(isPlaying ? "Stop" : "Play"),
                onPressed: onToggle,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isPlaying ? Theme.of(context).colorScheme.redContainer : Theme.of(context).colorScheme.greenContainer,
                  foregroundColor: isPlaying ? Colors.red : Colors.green,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension ColorSchemeExt on ColorScheme {
  Color get greenContainer => Colors.green.withOpacity(0.2);
  Color get redContainer => Colors.red.withOpacity(0.2);
}
