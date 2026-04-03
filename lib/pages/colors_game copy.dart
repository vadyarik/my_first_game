import 'dart:async';

import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart'; // ← Add TTS import
import '../providers/audio_provider.dart';
import '../widgets/audio_control.dart';
import 'main_page.dart';

class ColorsGame extends StatefulWidget {
  const ColorsGame({super.key});

  @override
  State<ColorsGame> createState() => _ColorsGameState();
}

class _ColorsGameState extends State<ColorsGame> with TickerProviderStateMixin {
  late AnimationController _backgroundController;
  late AnimationController _colorChangeController;

  // ✅ Text-to-Speech instance
  final FlutterTts _flutterTts = FlutterTts();
  bool _ttsReady = false;
  bool _isSpeaking = false;

  // Game state
  List<Balloon> balloons = [];
  Color targetColor = Colors.red;
  String targetColorName = 'Красный';
  int score = 0;
  int balloonsPopped = 0;
  int balloonsUntilColorChange = 7; // Change color every 5-10 balloons
  bool _isGameActive = true;
  bool _gameStarted = false;
  OverlayEntry? _notificationOverlay;
  Timer? _notificationTimer;

  DateTime? _lastTapTime;

  // Available colors
  final List<ColorData> availableColors = [
    ColorData(Colors.red, 'Красный', 'assets/sounds/colors/red.mp3'),
    ColorData(Colors.blue, 'Синий', 'assets/sounds/colors/blue.mp3'),
    ColorData(Colors.green, 'Зеленый', 'assets/sounds/colors/green.mp3'),
    ColorData(Colors.yellow, 'Жёлтый', 'assets/sounds/colors/yellow.mp3'),
  ];

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _initializeTTS();
    _initializeBalloons();
    _selectRandomTargetColor();
    _startBackgroundMusic();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _preloadSounds();
    });

    //or
/*
      WidgetsBinding.instance.addPostFrameCallback((_) {
    context.read<AudioProvider>().preloadSounds([
      'assets/sounds/pop.mp3',
      'assets/sounds/click.mp3',
      'assets/sounds/colors/red.mp3',
      'assets/sounds/colors/blue.mp3',
      'assets/sounds/colors/green.mp3',
      'assets/sounds/colors/yellow.mp3',
    ]);
  });*/
  }

  void _initAnimations() {
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
    _backgroundController.repeat();

    _colorChangeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  Future<void> _preloadSounds() async {
    try {
      final audioProvider = context.read<AudioProvider>();

      // Preload frequently used sounds
      // This triggers caching in audioplayers
      //await audioProvider.playSoundEffect('assets/sounds/pop.mp3');
      //await audioProvider.playSoundEffect('assets/sounds/click.mp3');

      // Preload color sounds (optional - may increase initial load time)
      // for (var color in ['red', 'blue', 'green', 'yellow']) {
      //   await audioProvider.playSoundEffect('assets/sounds/colors/$color.mp3');
      // }

      debugPrint('Sounds preloaded');
    } catch (e) {
      debugPrint('Preload error (non-critical): $e');
      // Don't crash - sounds will load on first use
    }
  }

// ✅ Initialize Text-to-Speech
  Future<void> _initializeTTS() async {
    try {
      // Configure TTS
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(0.4); // Slower for kids
      await _flutterTts.setPitch(1.2); // Slightly higher, friendlier voice
      await _flutterTts.setVolume(1.0);

      // Listen for completion
      _flutterTts.setCompletionHandler(() {
        _isSpeaking = false;
      });

      // Listen for errors
      _flutterTts.setErrorHandler((msg) {
        debugPrint('TTS Error: $msg');
        _isSpeaking = false;
      });

      _ttsReady = true;
      debugPrint('TTS initialized');

      // ✅ Announce game start after short delay
      Future.delayed(const Duration(milliseconds: 1000), () {
        if (mounted && _gameStarted) {
          _announceGameStart();
        }
      });
    } catch (e) {
      debugPrint('TTS initialization failed: $e');
      _ttsReady = false;
    }
  }

  // ✅ Speak text with queue management
  Future<void> _speak(String text, {bool interrupt = false}) async {
    if (!_ttsReady /*|| _isMuted*/) return;

    try {
      if (interrupt) {
        await _flutterTts.stop();
      }

      // Wait if already speaking (queue naturally)
      if (_isSpeaking) {
        await Future.delayed(const Duration(milliseconds: 500));
      }

      _isSpeaking = true;
      await _flutterTts.speak(text);
      debugPrint('TTS: $text');
    } catch (e) {
      debugPrint('TTS speak error: $e');
      _isSpeaking = false;
      // Fallback: show visual notification
      _showNotification(text, targetColor);
    }
  }

  // ✅ Announce game start
  void _announceGameStart() {
     // ✅ Wrap in addPostFrameCallback
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && _gameStarted) {
      _speak("Привет! Найди $targetColorName шарики. Нажми на них, чтобы лопнуть!", interrupt: true);
    }
  });
  }

  // ✅ Announce new target color
  void _announceTargetColor(String colorName) {
    final phrases = [
      "Молодец! А сейчас найди $colorName шарики!",
      "А теперь новый цвет! Найди $colorName шарики!",
      "Ты чемпион! Попробуй найди $colorName шарики!",
    ];
    final random = math.Random();
    _speak(phrases[random.nextInt(phrases.length)], interrupt: true);
  }

  // ✅ Announce correct pop
  void _announceCorrectPop(String colorName) {
    final phrases = [
      "Да! $colorName!",
      "Отлично! $colorName!",
      "Молодец! Это $colorName!",
      "Йухууу! $colorName!",
    ];
    final random = math.Random();
    _speak(phrases[random.nextInt(phrases.length)]);
  }

  // ✅ Announce incorrect pop (gentle)
  void _announceIncorrectPop(String selectedColor, String targetColorName) {
    final phrases = [
      "Ой! Это $selectedColor. А надо найти $targetColorName!",
      "Попробуй снова! Поищи $targetColorName шарики!",
      "Ой-ёй! Нам нужны $targetColorName шарики!",
    ];
    final random = math.Random();
    _speak(phrases[random.nextInt(phrases.length)]);
  }

  // ✅ Announce victory
  void _announceVictory() {
    _speak("Превосходно! Ты нашел все цвета! Ты чемпион!",
        interrupt: true);
  }

  void _initializeBalloons() {
    balloons = [];
    final random = math.Random();

    for (var colorData in availableColors) {
      for (int i = 0; i < 5; i++) {
        balloons.add(_createBalloon(colorData, random));
      }
    }
  }

  Balloon _createBalloon(ColorData colorData, math.Random random) {
    // Ensure no overlapping
    Offset position;
    bool overlaps;
    int attempts = 0;

    do {
      overlaps = false;
      position = Offset(
        random.nextDouble() * 0.8 + 0.1, // 10%-90% of screen width
        random.nextDouble() * 0.6 + 0.15, // 15%-75% of screen height
      );

      // Check for overlaps with existing balloons
      for (var existingBalloon in balloons) {
        final distance = (position - existingBalloon.position).distance;
        if (distance < 0.15) {
          // Minimum distance between balloons
          overlaps = true;
          break;
        }
      }

      attempts++;
    } while (overlaps && attempts < 50);

    return Balloon(
      id: DateTime.now().millisecondsSinceEpoch + random.nextInt(10000),
      color: colorData.color,
      colorName: colorData.name,
      soundPath: colorData.soundPath,
      position: position,
      size: 60 + random.nextDouble() * 20, // 60-80 pixels
      swayOffset: random.nextDouble() * 2 * math.pi,
      swaySpeed: 0.5 + random.nextDouble() * 0.5,
      isInflating: true,
    );
  }

  void _selectRandomTargetColor() {
    final random = math.Random();
    final newColorData =
        availableColors[random.nextInt(availableColors.length)];

    setState(() {
      targetColor = newColorData.color;
      targetColorName = newColorData.name;
      balloonsUntilColorChange = 5 + random.nextInt(6); // 5-10 balloons
      balloonsPopped = 0;
    });

    _colorChangeController.forward().then((_) {
      _colorChangeController.reverse();
    });

    // ✅ FIX: Wrap notification in addPostFrameCallback
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _announceTargetColor(targetColorName);
        _showNotification('Find $targetColorName balloons! 🎈', targetColor);
      }
    });

    // ✅ Voice announcement for new color (with visual fallback)
    _announceTargetColor(targetColorName);
    _showNotification('Find $targetColorName balloons! 🎈', targetColor);
    // Announce the new color
    //_playColorSound(targetColorName, targetColor);
  }

  void _showNotification(String message, Color color) {
    // Remove existing notification
    _removeNotification();

    // Create new overlay
    _notificationOverlay = OverlayEntry(
      builder: (context) => Positioned(
        left: 20,
        right: 20,
        top: 100,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
            decoration: BoxDecoration(
              color: color.withOpacity(0.95),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.5),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.color_lens,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(width: 15),
                Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Insert overlay
    Overlay.of(context).insert(_notificationOverlay!);

    // Auto-remove after duration
    _notificationTimer?.cancel();
    _notificationTimer = Timer(const Duration(milliseconds: 800), () {
      _removeNotification();
    });
  }

  void _removeNotification() {
    _notificationTimer?.cancel();
    _notificationOverlay?.remove();
    _notificationOverlay = null;
  }

  void _startBackgroundMusic() {
    context
        .read<AudioProvider>()
        .playBackgroundMusic('assets/music/back_5.mp3');
  }

  void _playColorSound(String colorName, Color color) {
    try {
      debugPrint('Playing sound for color: $colorName');

      // ✅ Use custom overlay instead of SnackBar
      _showNotification('Ты нашел $colorName шарик! 🎈', color);
    } catch (e) {
      debugPrint('Sound file not found for color $colorName: $e');
    }
  }

  void _onBalloonTapped(Balloon balloon) {
    if (!_isGameActive) return;

    // Debounce rapid taps
    final now = DateTime.now();
    if (_lastTapTime != null &&
        now.difference(_lastTapTime!) < const Duration(milliseconds: 200)) {
      return;
    }
    _lastTapTime = now;

    setState(() {
      balloon.isPopping = true;
    });

    // Play pop sound
    _playPopSound();
//    context.read<AudioProvider>().playSoundEffect('assets/sounds/pop.mp3');

    /* // Announce color
    _playColorSound(balloon.colorName, balloon.color);

    // Update score
    setState(() {
      if (balloon.color == targetColor) {
        score += 10;
        balloonsPopped++;
      } else {
        score = math.max(0, score - 5); // Penalty for wrong color
      }
    });*/

     // ✅ FIX: Wrap voice/notification in addPostFrameCallback
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    
    if (balloon.color == targetColor) {
      _announceCorrectPop(balloon.colorName);
    } else {
      _announceIncorrectPop(balloon.colorName, targetColorName);
    }
  });

    // ✅ Voice feedback based on correctness
    if (balloon.color == targetColor) {
      _announceCorrectPop(balloon.colorName);
      setState(() {
        score += 10;
        balloonsPopped++;
      });
    } else {
      _announceIncorrectPop(balloon.colorName, targetColorName);
      setState(() {
        score = math.max(0, score - 5);
      });
    }

    // Remove balloon after pop animation
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;

      setState(() {
        balloons.removeWhere((b) => b.id == balloon.id);

        // Add new balloon in random location
        final random = math.Random();
        final colorData = availableColors.firstWhere(
          (c) => c.color == balloon.color,
          orElse: () => availableColors[0],
        );
        balloons.add(_createBalloon(colorData, random));

        // Check if we should change target color
        if (balloonsPopped >= balloonsUntilColorChange) {
          _selectRandomTargetColor();
        }
      });
    });
  }

  Future<void> _playPopSound() async {
    try {
      // context.read<AudioProvider>().playSoundEffect('assets/sounds/pop.mp3');
      await _flutterTts.setLanguage("ru-RU");
      await _flutterTts.setPitch(1.2);
      await _flutterTts.speak("поп");
      debugPrint('Playing pop sound');
    } catch (e) {
      debugPrint('Pop sound not found: $e');
      // Don't crash
    }
  }

  void _returnToMenu() {
    setState(() {
      _isGameActive = false;
    });
    // context.read<AudioProvider>().stopBackgroundMusic();
    // Stop game-specific music, main page will start its own
    context
        .read<AudioProvider>()
        .playBackgroundMusic('assets/music/back_3.mp3');

    _flutterTts.stop(); // Stop any pending speech
    //_removeNotification();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const MainPage()),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _colorChangeController.dispose();
    _flutterTts.stop(); // ✅ Stop TTS on dispose
    //_flutterTts.dispose(); // ✅ Release TTS resources
    _removeNotification(); // ✅ Clean up overlay
    _notificationTimer?.cancel(); // ✅ Clean up timer
    // context.read<AudioProvider>().stopBackgroundMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    if (!_gameStarted) {
      return _buildStartScreen();
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF87CEEB), // Sky blue
              Color(0xFFE0F6FF),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Animated background (clouds)
            _buildAnimatedBackground(),

            // Target color display (top center)
            Positioned(
              left: 0,
              right: 0,
              top: 20,
              child: _buildTargetColorDisplay(),
            ),

            // Score display (top right)
            Positioned(
              right: 20,
              top: 20,
              child: _buildScoreDisplay(),
            ),

            // Balloons
            ...balloons.map((balloon) => _buildBalloon(balloon, screenSize)),

            // Return button (bottom left)
            Positioned(
              left: 20,
              bottom: 20,
              child: _buildReturnButton(),
            ),

            // Audio control (bottom right)
            Positioned(
              right: 20,
              bottom: 20,
              child: const AudioControl(),
            ),

            // Progress indicator
            Positioned(
              left: 20,
              top: 20,
              child: _buildProgressIndicator(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStartScreen() {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF87CEEB), Color(0xFFE0F6FF)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                '🎈 Learn Colors! 🎈',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      color: Colors.black26,
                      offset: Offset(2, 2),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: _startGame,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 50, vertical: 25),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  '🔊 Tap to Start!',
                  style: TextStyle(fontSize: 24, color: Colors.white),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                '(Enable sound for best experience)',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _startGame() {
    setState(() {
      _gameStarted = true;
    });

    // ✅ Initialize audio AFTER user interaction (required on web)
    _startBackgroundMusic();

    // Announce game start
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _announceGameStart();
      }
    });
  }

  Widget _buildAnimatedBackground() {
    return AnimatedBuilder(
      animation: _backgroundController,
      builder: (context, child) {
        return CustomPaint(
          painter: ColorsGameBackgroundPainter(
            animationValue: _backgroundController.value,
          ),
          size: Size.infinite,
        );
      },
    );
  }

  Widget _buildTargetColorDisplay() {
    return AnimatedBuilder(
      animation: _colorChangeController,
      builder: (context, child) {
        final scale = 0.8 + (_colorChangeController.value * 0.2);
        return Transform.scale(
          scale: scale,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
            decoration: BoxDecoration(
              color: targetColor.withOpacity(0.9),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: targetColor.withOpacity(0.5),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.color_lens,
                  color: Colors.white,
                  size: 30,
                ),
                const SizedBox(width: 15),
                Text(
                  'Найди: $targetColorName',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildScoreDisplay() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star, color: Colors.amber, size: 28),
          const SizedBox(width: 10),
          Text(
            '$score',
            style: const TextStyle(
              color: Colors.blue,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    final progress = balloonsPopped / balloonsUntilColorChange;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.green, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${balloonsPopped}/${balloonsUntilColorChange}',
            style: const TextStyle(
              color: Colors.green,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            width: 100,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: BorderRadius.circular(4),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: FractionallySizedBox(
                widthFactor: progress.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green, Colors.lightGreen],
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalloon(Balloon balloon, Size screenSize) {
    final x = screenSize.width * balloon.position.dx;
    final y = screenSize.height * balloon.position.dy;

    return Positioned(
      left: x - balloon.size / 2,
      top: y - balloon.size / 2,
      child: GestureDetector(
        onTap: () => _onBalloonTapped(balloon),
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _backgroundController,
            balloon.inflationController ?? AnimationController(vsync: this)
          ]),
          builder: (context, child) {
            // Sway animation
            final sway = math.sin(
                  _backgroundController.value *
                          2 *
                          math.pi *
                          balloon.swaySpeed +
                      balloon.swayOffset,
                ) *
                10;

            // Inflation animation
            double scale = 1.0;
            if (balloon.isInflating) {
              scale = 0.0; // Will animate to 1.0
            }
            if (balloon.isPopping) {
              scale = 1.5; // Expand before disappearing
            }

            return Transform.translate(
              offset: Offset(sway, 0),
              child: Transform.scale(
                scale: balloon.isPopping ? 1.5 : 1.0,
                child: Opacity(
                  opacity: balloon.isPopping ? 0.0 : 1.0,
                  child: _buildBalloonVisual(balloon),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBalloonVisual(Balloon balloon) {
    return Container(
      width: balloon.size,
      height: balloon.size * 1.2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Balloon body
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  balloon.color.withOpacity(0.8),
                  balloon.color,
                  balloon.color.withOpacity(0.6),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: balloon.color.withOpacity(0.5),
                  blurRadius: 15,
                  spreadRadius: 3,
                ),
                BoxShadow(
                  color: Colors.white.withOpacity(0.3),
                  blurRadius: 5,
                  offset: const Offset(-5, -5),
                ),
              ],
            ),
          ),
          // Shine effect
          Positioned(
            left: balloon.size * 0.15,
            top: balloon.size * 0.15,
            child: Container(
              width: balloon.size * 0.2,
              height: balloon.size * 0.3,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.6),
                shape: BoxShape.circle,
              ),
            ),
          ),
          // String
          Positioned(
            bottom: -balloon.size * 0.3,
            child: Container(
              width: 2,
              height: balloon.size * 0.4,
              color: Colors.grey.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReturnButton() {
    return GestureDetector(
      onTap: _returnToMenu,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.7),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white38),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withOpacity(0.3),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: const Icon(
          Icons.menu,
          color: Colors.white,
          size: 30,
        ),
      ),
    );
  }
}

// Models
class ColorData {
  final Color color;
  final String name;
  final String soundPath;

  ColorData(this.color, this.name, this.soundPath);
}

class Balloon {
  final int id;
  final Color color;
  final String colorName;
  final String soundPath;
  final Offset position;
  final double size;
  final double swayOffset;
  final double swaySpeed;
  bool isInflating;
  bool isPopping;
  AnimationController? inflationController;

  Balloon({
    required this.id,
    required this.color,
    required this.colorName,
    required this.soundPath,
    required this.position,
    required this.size,
    required this.swayOffset,
    required this.swaySpeed,
    this.isInflating = true,
    this.isPopping = false,
    this.inflationController,
  });
}

// Background painter with clouds
class ColorsGameBackgroundPainter extends CustomPainter {
  final double animationValue;

  ColorsGameBackgroundPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.4)
      ..style = PaintingStyle.fill;

    // Draw animated clouds
    for (int i = 0; i < 5; i++) {
      final x = (size.width * (0.1 + i * 0.2) + animationValue * 100) %
              (size.width + 200) -
          100;
      final y = size.height * (0.1 + i * 0.15);
      _drawCloud(canvas, Offset(x, y), paint);
    }

    // Draw sun
    final sunPaint = Paint()
      ..color = Colors.yellow.withOpacity(0.6)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.15),
      40,
      sunPaint,
    );
  }

  void _drawCloud(Canvas canvas, Offset position, Paint paint) {
    canvas.drawCircle(position, 30, paint);
    canvas.drawCircle(position + const Offset(25, 0), 25, paint);
    canvas.drawCircle(position + const Offset(-25, 0), 25, paint);
    canvas.drawCircle(position + const Offset(0, -15), 20, paint);
  }

  @override
  bool shouldRepaint(covariant ColorsGameBackgroundPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
