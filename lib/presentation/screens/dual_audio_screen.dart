import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/audio_provider.dart';
import '../widgets/deck_widget.dart';

class DualAudioScreen extends ConsumerWidget {
  const DualAudioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;

    return Scaffold(
      appBar: AppBar(
        title: const Text('DJ STUDIO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70),
            onPressed: () {
              ref.invalidate(audioFilesProvider);
            },
          ),
        ],
      ),
      body: SafeArea(
        child: isPortrait
            ? Column(
                children: [
                  const Expanded(child: DeckWidget(index: 1)),
                  Container(height: 2, color: Colors.white12),
                  const Expanded(child: DeckWidget(index: 2)),
                ],
              )
            : Row(
                children: [
                  const Expanded(child: DeckWidget(index: 1)),
                  Container(width: 2, color: Colors.white12),
                  const Expanded(child: DeckWidget(index: 2)),
                ],
              ),
      ),
    );
  }
}
