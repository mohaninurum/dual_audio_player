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

  final String _url1 = 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3';
  final String _url2 = 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3';

  @override
  void initState() {
    super.initState();
    _requestPermissions();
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

  Future<void> _toggleAudio(int playerIndex, String url, String outputType) async {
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
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Card(
              child: ListTile(
                title: const Text('Audio 1 (Bluetooth)'),
                subtitle: const Text('Routes to Bluetooth A2DP if connected'),
                trailing: IconButton(
                  icon: Icon(_isPlaying1 ? Icons.stop : Icons.play_arrow),
                  onPressed: () => _toggleAudio(1, _url1, 'bluetooth'),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: ListTile(
                title: const Text('Audio 2 (Phone Speaker)'),
                subtitle: const Text('Routes to Internal Speaker'),
                trailing: IconButton(
                  icon: Icon(_isPlaying2 ? Icons.stop : Icons.play_arrow),
                  onPressed: () => _toggleAudio(2, _url2, 'speaker'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
