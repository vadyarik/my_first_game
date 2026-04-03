import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'providers/audio_provider.dart';
import 'pages/loading_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
    // ✅ Handle Audio Focus (Android/iOS) - Dart code, NOT native
  AudioPlayer.global.setAudioContext(AudioContext(
    android: AudioContextAndroid(
      isSpeakerphoneOn: false,
      stayAwake: false,
      contentType: AndroidContentType.music,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.gain,
    ),
    iOS: const AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: [
        AVAudioSessionOptions.mixWithOthers,
        AVAudioSessionOptions.duckOthers,
      ],
    ),
  ));
  
  // ✅ Listen to audio focus changes
  /*AudioPlayer.global.onAudioFocusChanged.listen((event) {
    debugPrint('Audio focus changed: $event');
    // Optional: pause/resume music based on focus
    // This is handled automatically by AudioContext above
  });*/
  
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  /*
    AudioPlayer.global.onAudioFocusChanged.listen((event) {
    if (event == AudioFocusChange.duck) {
      // Lower volume temporarily
    } else if (event == AudioFocusChange.pause) {
      // Pause music
    }
  });*/
  
  runApp(
    ChangeNotifierProvider(
      create: (_) => AudioProvider(),
      child: const GameApp(),
    ),
  );
}

class GameApp extends StatelessWidget {
  const GameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Game App',
      debugShowCheckedModeBanner: false,
      home: const LoadingPage(),
    );
  }
}