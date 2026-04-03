import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/audio_provider.dart';

class AudioControl extends StatelessWidget {
  const AudioControl({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AudioProvider>(
      builder: (context, audioProvider, child) {
        return GestureDetector(
          onTap: () => audioProvider.toggleMute(),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: audioProvider.isMuted 
                  ? Colors.red.withOpacity(0.7) 
                  : Colors.green.withOpacity(0.7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white38),
              boxShadow: [
                BoxShadow(
                  color: audioProvider.isMuted 
                      ? Colors.red.withOpacity(0.3) 
                      : Colors.green.withOpacity(0.3),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                audioProvider.isMuted ? Icons.volume_off : Icons.volume_up,
                key: ValueKey<bool>(audioProvider.isMuted),
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        );
      },
    );
  }
}