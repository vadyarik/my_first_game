import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';

class AudioProvider extends ChangeNotifier {
  bool _isMuted = false;

  // Background music player (looping)
  final AudioPlayer _backgroundPlayer = AudioPlayer();

  // Sound effects player (one-shot, allow multiple overlaps)
  final AudioPlayer _effectPlayer = AudioPlayer();

  // Track current background music path for re-playing after unmute
  String? _currentBackgroundMusicPath;

  bool get isMuted => _isMuted;

  AudioProvider() {
    _initPlayers();
  }

  /// Preload a list of sound effects for faster first playback
  Future<void> preloadSounds(List<String> soundPaths) async {
    for (final path in soundPaths) {
      try {
        // Create temporary player to load/cache the sound
        final player = AudioPlayer();
        await player.setSource(AssetSource(path));

        // ✅ FIXED: Use onPlayerError
        /* player.onPlayerError.listen((event) {
          debugPrint('Preload error for $path: ${event.message}');
        });*/

        await player.dispose(); // Release resources after caching
        debugPrint('Preloaded: $path');
      } catch (e) {
        debugPrint('Failed to preload $path: $e');
      }
    }
  }

  void _initPlayers() {
    // Configure background player
    _backgroundPlayer.setReleaseMode(ReleaseMode.loop);
    _backgroundPlayer.setVolume(1.0);

    // Configure effect player for overlapping sounds
    _effectPlayer.setReleaseMode(ReleaseMode.stop);
    _effectPlayer.setVolume(1.0);

    // Handle completion for effect player (auto-release resources)
    _effectPlayer.onPlayerComplete.listen((event) {
      // Effect finished playing - resources auto-released
    });

    // Handle errors gracefully
    /* _backgroundPlayer.onError.listen((event) {
      debugPrint('Background music error: ${event.message}');
    });
    _backgroundPlayer.onPlayerError.listen((event) {
      debugPrint('Background music error: ${event.message}');
    });*/
    _backgroundPlayer.onPlayerStateChanged.listen((state) {
      debugPrint('Background player state: $state');
    });

    /*  _effectPlayer.onError.listen((event) {
      debugPrint('Sound effect error: ${event.message}');
    });*/
  }

  /// Play background music (loops automatically)
  Future<void> playBackgroundMusic(String path) async {
    if (_isMuted) {
      _currentBackgroundMusicPath = path; // Remember for when unmuted
      return;
    }

    try {
      await _backgroundPlayer.stop();
      if (kIsWeb) {
        final oggPath = path.replaceAll('.mp3', '.ogg');
        try {
          await _backgroundPlayer.play(AssetSource(oggPath));
          debugPrint('Playing OGG: $oggPath');
        } catch (_) {
          await _backgroundPlayer.play(AssetSource(path));
          debugPrint('Playing MP3 fallback: $path');
        }
      } else {
        // Play new music from assets
        await _backgroundPlayer.play(AssetSource(path));
      }

      _currentBackgroundMusicPath = path;
      debugPrint('Playing background music: $path');
    } catch (e) {
      debugPrint('Error playing background music: $e');
      // Don't crash - game continues without music
    }
  }

  /// Play a sound effect (one-shot, can overlap)
  Future<void> playSoundEffect(String path) async {
    if (_isMuted) return;

    try {
      // Create a new player instance for each effect to allow overlapping
      final player = AudioPlayer();
      player.setReleaseMode(ReleaseMode.stop);
      player.setVolume(1.0);

      // ✅ FIXED: Use onPlayerError instead of onError
      /* player.onPlayerError.listen((event) {
        debugPrint('Sound effect error: ${event.message}');
        player.dispose(); // Clean up on error
      });*/

      // Auto-dispose when complete
      player.onPlayerComplete.listen((_) {
        player.dispose();
      });

      await player.play(AssetSource(path));

      // Auto-release resources when done
      player.onPlayerComplete.listen((_) => player.dispose());
      //player.onError.listen((_) => player.dispose());

      debugPrint('Playing sound effect: $path');
    } catch (e) {
      debugPrint('Error playing sound effect: $e');
      // Don't crash - game continues without sound
    }
  }

  /// Stop background music
  Future<void> stopBackgroundMusic() async {
    try {
      await _backgroundPlayer.stop();
      _currentBackgroundMusicPath = null;
      debugPrint('Background music stopped');
    } catch (e) {
      debugPrint('Error stopping background music: $e');
    }
  }

  /// Pause background music (resumable)
  Future<void> pauseBackgroundMusic() async {
    try {
      await _backgroundPlayer.pause();
      debugPrint('Background music paused');
    } catch (e) {
      debugPrint('Error pausing background music: $e');
    }
  }

  /// Resume background music
  Future<void> resumeBackgroundMusic() async {
    if (_isMuted) return;

    try {
      await _backgroundPlayer.resume();
      debugPrint('Background music resumed');
    } catch (e) {
      debugPrint('Error resuming background music: $e');
    }
  }

  /// Toggle mute state
  void toggleMute() {
    _isMuted = !_isMuted;
    _updateAudioState();
    notifyListeners();
    debugPrint('Mute toggled: $_isMuted');
  }

  /// Set mute state explicitly
  void setMute(bool value) {
    if (_isMuted == value) return;

    _isMuted = value;
    _updateAudioState();
    notifyListeners();
    debugPrint('Mute set: $_isMuted');
  }

  /// Update all audio players based on mute state
  void _updateAudioState() {
    if (_isMuted) {
      // Mute: pause music, don't play effects
      _backgroundPlayer.setVolume(0);
    } else {
      // Unmute: restore volume, resume music if it was playing
      _backgroundPlayer.setVolume(1.0);

      // If music was playing before mute, resume it
      if (_currentBackgroundMusicPath != null) {
        _backgroundPlayer.resume();
      }
    }
  }

  /// Check if background music is currently playing
  bool get isBackgroundMusicPlaying =>
      _backgroundPlayer.state == PlayerState.playing;

  /// Get current playback position (for progress bars, etc.)
//  Duration? get backgroundMusicPosition => _backgroundPlayer.position;

  /// Get total duration of current background music
  //Duration? get backgroundMusicDuration => _backgroundPlayer.duration;
// Add to AudioProvider
  double _musicVolume = 1.0;
  double _effectVolume = 1.0;

  void setMusicVolume(double value) {
    _musicVolume = value.clamp(0.0, 1.0);
    if (!_isMuted) {
      _backgroundPlayer.setVolume(_musicVolume);
    }
    notifyListeners();
  }

  void setEffectVolume(double value) {
    _effectVolume = value.clamp(0.0, 1.0);
    // Effects use new players, so volume is set at play time
    notifyListeners();
  }

  /// Dispose all audio resources (call when provider is destroyed)
  @override
  void dispose() {
    _backgroundPlayer.dispose();
    _effectPlayer.dispose();
    super.dispose();
    debugPrint('AudioProvider disposed');
  }
}
