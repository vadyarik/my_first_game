import 'dart:async';

import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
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

  // Text-to-Speech
  final FlutterTts _flutterTts = FlutterTts();
  bool _ttsReady = false;
  bool _isSpeaking = false;

  // Game state
  List<Balloon> balloons = [];
  Color targetColor = Colors.red;
  String targetColorName = 'Red';
  int score = 0;
  int balloonsPopped = 0;
  int balloonsUntilColorChange = 7;
  bool _isGameActive = true;
  bool _gameStarted = false;

  // Physics state
  late Size _screenSize;
  late double _balloonSize; // 15% of smaller screen dimension
  final double _collisionDamping = 0.7; // Energy loss on collision
  final double _windStrength = 0.15; // Sway intensity

  // 6 colors with 3 balloons each
  final List<ColorData> availableColors = [
    ColorData(Colors.yellow, 'Yellow', 'assets/sounds/colors/yellow.mp3'),
    ColorData(Colors.orange, 'Orange', 'assets/sounds/colors/orange.mp3'),
    ColorData(Colors.green, 'Green', 'assets/sounds/colors/green.mp3'),
    ColorData(Colors.blue, 'Blue', 'assets/sounds/colors/blue.mp3'),
    ColorData(Colors.red, 'Red', 'assets/sounds/colors/red.mp3'),
    ColorData(Colors.purple, 'Purple', 'assets/sounds/colors/purple.mp3'),
  ];

  // Overlay/notification state
  OverlayEntry? _notificationOverlay;
  Timer? _notificationTimer;
  DateTime? _lastTapTime;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _initializeTTS();

    // Initialize physics after first frame (when we have screen size)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _screenSize = MediaQuery.of(context).size;
        _balloonSize = _screenSize.shortestSide * 0.15; // 15% of smaller side
        _initializeBalloons();
        _selectRandomTargetColor();

        if (!kIsWeb) {
          _startBackgroundMusic();
        }
      }
    });
  }

  void _initAnimations() {
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _backgroundController.repeat();

    _colorChangeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  // Initialize Text-to-Speech
  Future<void> _initializeTTS() async {
    try {
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(1);
      await _flutterTts.setPitch(1.2);
      await _flutterTts.setVolume(1.0);

      _flutterTts.setCompletionHandler(() => _isSpeaking = false);
      _flutterTts.setErrorHandler((msg) {
        debugPrint('TTS Error: $msg');
        _isSpeaking = false;
      });

      _ttsReady = true;
      debugPrint('TTS initialized');
    } catch (e) {
      debugPrint('TTS initialization failed: $e');
      _ttsReady = false;
    }
  }

  // Speak text with queue management
  Future<void> _speak(String text, {bool interrupt = false}) async {
    if (!_ttsReady || context.read<AudioProvider>().isMuted) return;

    try {
      if (interrupt) await _flutterTts.stop();
      if (_isSpeaking) await Future.delayed(const Duration(milliseconds: 500));

      _isSpeaking = true;
      await _flutterTts.speak(text);
      debugPrint('TTS: $text');
    } catch (e) {
      debugPrint('TTS speak error: $e');
      _isSpeaking = false;
      _showNotification(text, targetColor);
    }
  }

  // Announce game start
  void _announceGameStart() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _gameStarted) {
        _speak("Welcome! Find the $targetColorName balloons. Tap them to pop!",
            interrupt: true);
      }
    });
  }

  // Announce new target color
  void _announceTargetColor(String colorName) {
    final phrases = [
      "Great job! Now find the $colorName balloons!",
      "New color! Find all the $colorName balloons!",
      "Let's find the $colorName balloons! Tap tap!",
    ];
    final random = math.Random();
    _speak(phrases[random.nextInt(phrases.length)], interrupt: true);
  }

  // Announce correct pop
  void _announceCorrectPop(String colorName) {
    final phrases = [
      "Yes! $colorName!",
      "Good job! $colorName!",
      "Perfect! That's $colorName!",
      "Yay! $colorName!",
    ];
    final random = math.Random();
    _speak(phrases[random.nextInt(phrases.length)]);
  }

  // Announce incorrect pop (gentle)
  void _announceIncorrectPop(String selectedColor, String targetColorName) {
    final phrases = [
      "Oops! That's $selectedColor. Find $targetColorName!",
      "Try again! Look for $targetColorName balloons!",
      "Almost! We need $targetColorName balloons!",
    ];
    final random = math.Random();
    _speak(phrases[random.nextInt(phrases.length)]);
  }

  // Announce victory
  void _announceVictory() {
    _speak("Amazing! You found all the colors! You're a color master!",
        interrupt: true);
  }

  // Initialize balloons with physics
  void _initializeBalloons() {
    balloons = [];
    final random = math.Random();
    final padding = _balloonSize * 1.5;

    for (var colorData in availableColors) {
      for (int i = 0; i < 3; i++) {
        // 3 balloons per color
        balloons.add(_createBalloonWithPhysics(colorData, random, padding));
      }
    }
  }

  // In _createBalloonWithPhysics method:
  Balloon _createBalloonWithPhysics(
      ColorData colorData, math.Random random, double padding) {
    // Find non-overlapping position
    Offset position;
    bool overlaps;
    int attempts = 0;

    // ✅ Start balloons in CENTER 60% of screen (away from edges)
    final centerX = _screenSize.width * 0.5;
    final centerY = _screenSize.height * 0.35;
    final spreadX = _screenSize.width * 0.3; // 30% spread from center
    final spreadY = _screenSize.height * 0.25;

    do {
      overlaps = false;
      position = Offset(
        centerX + (random.nextDouble() - 0.5) * 2 * spreadX,
        centerY + (random.nextDouble() - 0.5) * 2 * spreadY,
      );

      for (var existingBalloon in balloons) {
        final distance = (position - existingBalloon.position).distance;
        final minDistance = _balloonSize * 1.3;
        if (distance < minDistance) {
          overlaps = true;
          break;
        }
      }
      attempts++;
    } while (overlaps && attempts < 100);

    // ✅ Start with ZERO velocity (let wind accelerate them naturally)
    final velocity = Offset(0, 0);

    return Balloon(
      id: DateTime.now().millisecondsSinceEpoch + random.nextInt(10000),
      color: colorData.color,
      colorName: colorData.name,
      soundPath: colorData.soundPath,
      position: position,
      velocity: velocity,
      size: _balloonSize,
      swayOffset: random.nextDouble() * 2 * math.pi,
      swaySpeed: 0.3 + random.nextDouble() * 0.4,
      isInflating: true,
      isPopping: false,
    );
  }

  // Update balloon physics (called every frame via AnimatedBuilder)
  void _updatePhysics(double deltaTime) {
    if (!_isGameActive || balloons.isEmpty) return;

    final random = math.Random();
    final time = _backgroundController.value * 2 * math.pi;

    // ✅ Calculate screen center (for center-seeking force)
    final centerX = _screenSize.width * 0.5;
    final centerY = _screenSize.height * 0.425; // Center of upper 85% area

    for (int i = 0; i < balloons.length; i++) {
      final balloon = balloons[i];
      final radius = balloon.size / 2;

      // ✅ STEP 1: Calculate wind sway (sinusoidal, changes direction)
      final swayForce =
          math.sin(time * balloon.swaySpeed + balloon.swayOffset) *
              _windStrength;

      // ✅ STEP 2: Calculate center-seeking force (very subtle!)
      final dxToCenter = centerX - balloon.position.dx;
      final dyToCenter = centerY - balloon.position.dy;
      final distanceToCenter =
          math.sqrt(dxToCenter * dxToCenter + dyToCenter * dyToCenter);

      // Normalize and apply very weak center force (0.001-0.005 is subtle)
      final centerForceStrength = 0.02; // Adjust: higher = stronger pull
      final centerForceX =
          (dxToCenter / distanceToCenter) * centerForceStrength;
      final centerForceY =
          (dyToCenter / distanceToCenter) * centerForceStrength;

      // ✅ STEP 3: Apply all forces to velocity (wind + center + random drift)
      balloon.velocity = Offset(
        balloon.velocity.dx +
            swayForce * deltaTime * 0.3 +
            centerForceX * deltaTime,
        balloon.velocity.dy +
            (random.nextDouble() - 0.5) * 0.01 * deltaTime +
            centerForceY * deltaTime,
      );

      // ✅ STEP 4: Apply velocity to position
      balloon.position = Offset(
        balloon.position.dx + balloon.velocity.dx,
        balloon.position.dy + balloon.velocity.dy,
      );

      // ✅ STEP 5: Boundary collision with strong correction
      // Left boundary
      if (balloon.position.dx - radius < 0) {
        balloon.position = Offset(radius + 2.0, balloon.position.dy);
        balloon.velocity = Offset(
          math.max(0.5, -balloon.velocity.dx) * _collisionDamping,
          balloon.velocity.dy * _collisionDamping,
        );
      }
      // Right boundary
      else if (balloon.position.dx + radius > _screenSize.width) {
        balloon.position =
            Offset(_screenSize.width - radius - 2.0, balloon.position.dy);
        balloon.velocity = Offset(
          math.min(-0.5, -balloon.velocity.dx) * _collisionDamping,
          balloon.velocity.dy * _collisionDamping,
        );
      }

      // Top boundary
      if (balloon.position.dy - radius < 0) {
        balloon.position = Offset(balloon.position.dx, radius + 2.0);
        balloon.velocity = Offset(
          balloon.velocity.dx * _collisionDamping,
          math.max(0.5, -balloon.velocity.dy) * _collisionDamping,
        );
      }
      // Bottom boundary (keep in upper 85%)
      else if (balloon.position.dy + radius > _screenSize.height * 0.85) {
        balloon.position = Offset(
            balloon.position.dx, _screenSize.height * 0.85 - radius - 2.0);
        balloon.velocity = Offset(
          balloon.velocity.dx * _collisionDamping,
          math.min(-0.5, -balloon.velocity.dy) * _collisionDamping,
        );
      }

      // ✅ STEP 6: Balloon-to-balloon collision
      for (int j = i + 1; j < balloons.length; j++) {
        final other = balloons[j];
        final dx = balloon.position.dx - other.position.dx;
        final dy = balloon.position.dy - other.position.dy;
        final distance = math.sqrt(dx * dx + dy * dy);
        final minDist = balloon.size;

        if (distance < minDist && distance > 0.001) {
          final nx = dx / distance;
          final ny = dy / distance;

          // Separate balloons immediately
          final overlap = (minDist - distance) / 2 + 1.0;
          balloon.position = Offset(
            balloon.position.dx + nx * overlap,
            balloon.position.dy + ny * overlap,
          );
          other.position = Offset(
            other.position.dx - nx * overlap,
            other.position.dy - ny * overlap,
          );

          // Exchange momentum
          final relativeVelocity = Offset(
            balloon.velocity.dx - other.velocity.dx,
            balloon.velocity.dy - other.velocity.dy,
          );

          final impulse = relativeVelocity.dx * nx + relativeVelocity.dy * ny;

          if (impulse < 0) {
            final impulseStrength = impulse * _collisionDamping;

            balloon.velocity = Offset(
              balloon.velocity.dx - impulseStrength * nx,
              balloon.velocity.dy - impulseStrength * ny,
            );
            other.velocity = Offset(
              other.velocity.dx + impulseStrength * nx,
              other.velocity.dy + impulseStrength * ny,
            );
          }
        }
      }

      // ✅ STEP 7: Velocity cap (prevent runaway speeds)
      final maxSpeed = 2.0;
      final currentSpeed = math.sqrt(
        balloon.velocity.dx * balloon.velocity.dx +
            balloon.velocity.dy * balloon.velocity.dy,
      );

      if (currentSpeed > maxSpeed) {
        balloon.velocity = Offset(
          balloon.velocity.dx / currentSpeed * maxSpeed,
          balloon.velocity.dy / currentSpeed * maxSpeed,
        );
      }

      // ✅ STEP 8: Random perturbation (prevents sync)
      if (random.nextDouble() < 0.03) {
        balloon.velocity = Offset(
          balloon.velocity.dx + (random.nextDouble() - 0.5) * 0.1,
          balloon.velocity.dy + (random.nextDouble() - 0.5) * 0.1,
        );
      }
    }
  }

  void _selectRandomTargetColor() {
    final random = math.Random();
    final newColorData =
        availableColors[random.nextInt(availableColors.length)];

    setState(() {
      targetColor = newColorData.color;
      targetColorName = newColorData.name;
      balloonsUntilColorChange = 5 + random.nextInt(6);
      balloonsPopped = 0;
    });

    _colorChangeController.forward().then((_) {
      _colorChangeController.reverse();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _announceTargetColor(targetColorName);
        _showNotification('Find $targetColorName balloons! 🎈', targetColor);
      }
    });
  }

  void _startBackgroundMusic() {
    context
        .read<AudioProvider>()
        .playBackgroundMusic('assets/music/colors_theme.mp3');
  }

  // Custom notification overlay
  void _showNotification(String message, Color color) {
    _removeNotification();

    _notificationOverlay = OverlayEntry(
      builder: (context) => Positioned(
        left: 200,
        right: 200,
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
                const Icon(Icons.color_lens, color: Colors.white, size: 28),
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

    Overlay.of(context).insert(_notificationOverlay!);

    _notificationTimer?.cancel();
    _notificationTimer = Timer(const Duration(milliseconds: 1500), () {
      _removeNotification();
    });
  }

  void _removeNotification() {
    _notificationTimer?.cancel();
    _notificationOverlay?.remove();
    _notificationOverlay = null;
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
    //context.read<AudioProvider>().playSoundEffect('assets/sounds/pop.mp3');

    // Voice feedback after build completes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (balloon.color == targetColor) {
        _announceCorrectPop(balloon.colorName);
      } else {
        _announceIncorrectPop(balloon.colorName, targetColorName);
      }
    });

    // Update score
    setState(() {
      if (balloon.color == targetColor) {
        score += 10;
        balloonsPopped++;
      } else {
        score = math.max(0, score - 5);
      }
    });

    // Remove balloon after pop animation
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;

      setState(() {
        balloons.removeWhere((b) => b.id == balloon.id);

        // Add new balloon of same color in random location
        final random = math.Random();
        final colorData = availableColors.firstWhere(
          (c) => c.color == balloon.color,
          orElse: () => availableColors[0],
        );
        final padding = _balloonSize * 1.5;
        balloons.add(_createBalloonWithPhysics(colorData, random, padding));

        // Check if we should change target color
        if (balloonsPopped >= balloonsUntilColorChange) {
          _selectRandomTargetColor();
        }
      });
    });
  }

  void _returnToMenu() {
    setState(() {
      _isGameActive = false;
    });
    _flutterTts.stop();
    _removeNotification();
    context.read<AudioProvider>().stopBackgroundMusic();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const MainPage()),
      (route) => false,
    );
  }

  void _startGame() {
    setState(() {
      _gameStarted = true;
    });

    if (kIsWeb) {
      _startBackgroundMusic();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _announceGameStart();
      }
    });
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _colorChangeController.dispose();
    _flutterTts.stop();
    //_flutterTts.dispose();
    _removeNotification();
    _notificationTimer?.cancel();
    context.read<AudioProvider>().stopBackgroundMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Show start screen on web until user interaction
    if (kIsWeb && !_gameStarted) {
      return _buildStartScreen();
    }

    // Update screen size if rotated
    final currentScreenSize = MediaQuery.of(context).size;
    if (currentScreenSize != _screenSize || _screenSize.width == 0) {
      _screenSize = currentScreenSize;
      _balloonSize = _screenSize.shortestSide * 0.15;

      // ✅ Reposition balloons that are now outside bounds
      for (var balloon in balloons) {
        balloon.size = _balloonSize;
        final radius = balloon.size / 2;

        // Clamp to screen bounds
        balloon.position = Offset(
          balloon.position.dx.clamp(radius + 2, _screenSize.width - radius - 2),
          balloon.position.dy
              .clamp(radius + 2, _screenSize.height * 0.85 - radius - 2),
        );

        // Reset velocity to prevent stuck state
        balloon.velocity = Offset(0, 0);
      }
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/colors_game_bg.png'),
            fit: BoxFit.cover, // Covers entire screen
            alignment: Alignment.center,
          ),
        ),
        child: Stack(
          children: [
            // Animated background with clouds
            _buildAnimatedBackground(),

// ✅ Optional: Semi-transparent overlay for better balloon visibility
            Positioned.fill(
              child: Container(
                color:
                    Colors.white.withOpacity(0.1), // Adjust opacity (0.0-0.3)
              ),
            ),

            // Target color display (top center)
            Positioned(
              left: 0,
              right: 0,
              top: 5,
              child: _buildTargetColorDisplay(),
            ),

            // Score display (top right)
            Positioned(
              right: 20,
              top: 20,
              child: _buildScoreDisplay(),
            ),

            // Balloons with physics animation
            _buildBalloonsWithPhysics(),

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

            // Progress indicator (top left)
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

  Widget _buildBalloonsWithPhysics() {
    return AnimatedBuilder(
      animation: _backgroundController,
      builder: (context, child) {
        // Update physics every frame
        _updatePhysics(_backgroundController.duration!.inMilliseconds / 1000);

        return Stack(
          children: balloons.map((balloon) => _buildBalloon(balloon)).toList(),
        );
      },
    );
  }

  Widget _buildBalloon(Balloon balloon) {
    return Positioned(
      left: balloon.position.dx - balloon.size / 2,
      top: balloon.position.dy - balloon.size / 2,
      child: GestureDetector(
        onTap: () => _onBalloonTapped(balloon),
        child: AnimatedBuilder(
          animation: _backgroundController,
          builder: (context, child) {
            // Add slight rotation based on velocity for visual feedback
            final rotation = balloon.velocity.dx * 0.1;

            return Transform.rotate(
              angle: rotation,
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
          // Balloon body with gradient
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  balloon.color.withOpacity(0.9),
                  balloon.color,
                  balloon.color.withOpacity(0.7),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: balloon.color.withOpacity(0.6),
                  blurRadius: 20,
                  spreadRadius: 4,
                ),
                BoxShadow(
                  color: Colors.white.withOpacity(0.4),
                  blurRadius: 8,
                  offset: const Offset(-5, -5),
                ),
              ],
            ),
          ),
          // Shine highlight
          Positioned(
            left: balloon.size * 0.15,
            top: balloon.size * 0.15,
            child: Container(
              width: balloon.size * 0.25,
              height: balloon.size * 0.35,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.7),
                shape: BoxShape.circle,
              ),
            ),
          ),
          // String
          Positioned(
            bottom: -balloon.size * 0.35,
            child: Container(
              width: 2,
              height: balloon.size * 0.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    balloon.color.withOpacity(0.5),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetColorDisplay() {
    return AnimatedBuilder(
      animation: _colorChangeController,
      builder: (context, child) {
        final scale = 0.5 + (_colorChangeController.value * 0.2);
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
                  'Find: $targetColorName',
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
                        blurRadius: 4),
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
                      borderRadius: BorderRadius.circular(30)),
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
  Offset position;
  Offset velocity; // Physics velocity
  double size;
  final double swayOffset;
  final double swaySpeed;
  bool isInflating;
  bool isPopping;

  Balloon({
    required this.id,
    required this.color,
    required this.colorName,
    required this.soundPath,
    required this.position,
    required this.velocity,
    required this.size,
    required this.swayOffset,
    required this.swaySpeed,
    this.isInflating = true,
    this.isPopping = false,
  });
}

// Background painter with animated clouds
class ColorsGameBackgroundPainter extends CustomPainter {
  final double animationValue;

  ColorsGameBackgroundPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.4)
      ..style = PaintingStyle.fill;

    // Draw animated clouds
    for (int i = 0; i < 6; i++) {
      final x = (size.width * (0.1 + i * 0.15) + animationValue * 80) %
              (size.width + 150) -
          75;
      final y = size.height * (0.1 + i * 0.12);
      _drawCloud(canvas, Offset(x, y), paint, 25 + i * 5);
    }

    // Draw sun
    final sunPaint = Paint()
      ..color = Colors.yellow.withOpacity(0.7)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.12),
      45,
      sunPaint,
    );

    // Sun rays
    final rayPaint = Paint()
      ..color = Colors.yellow.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 + animationValue * 2 * math.pi * 0.1;
      canvas.drawLine(
        Offset(size.width * 0.85 + math.cos(angle) * 50,
            size.height * 0.12 + math.sin(angle) * 50),
        Offset(size.width * 0.85 + math.cos(angle) * 70,
            size.height * 0.12 + math.sin(angle) * 70),
        rayPaint,
      );
    }
  }

  void _drawCloud(Canvas canvas, Offset position, Paint paint, double radius) {
    canvas.drawCircle(position, radius, paint);
    canvas.drawCircle(position + Offset(radius * 0.8, 0), radius * 0.85, paint);
    canvas.drawCircle(
        position + Offset(-radius * 0.8, 0), radius * 0.85, paint);
    canvas.drawCircle(position + Offset(0, -radius * 0.5), radius * 0.7, paint);
  }

  @override
  bool shouldRepaint(covariant ColorsGameBackgroundPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
