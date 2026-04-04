import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/game_object.dart';
import '../providers/audio_provider.dart';
import '../widgets/game_object_widget.dart';
import '../widgets/audio_control.dart';
import 'colors_game.dart';
import 'game_template.dart';
import 'kaleidoscope_game.dart';
import 'numbers_game.dart'; // ← Add this line

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> with TickerProviderStateMixin {
  late AnimationController _backgroundController;
  bool _isMusicPlaying = true;

  // Configure your game objects here
  final List<GameObject> gameObjects = [
    GameObject(
      id: 'numbers',
      name: 'Изучаем цифры',
      imagePath: 'assets/images/game1.png',
      soundPath: 'assets/music/back_1.mp3',
      x: 0.15,
      y: 0.2,
      width: 120,
      height: 120,
      gameRoute: '/numbers',
      animationType: AnimationType.bounce,
    ),
    GameObject(
      id: 'colors',
      name: 'Изучаем цвет',
      imagePath: 'assets/images/game2.png',
      soundPath: 'assets/music/back_2.mp3',
      x: 0.5,
      y: 0.3,
      width: 100,
      height: 100,
      gameRoute: '/colors',
      animationType: AnimationType.rotate,
    ),
    GameObject(
      id: 'kaleidoscope',
      name: 'Калейдоскоп',
      imagePath: 'assets/images/game3.png',
      soundPath: 'assets/music/back_3.mp3',
      x: 0.8,
      y: 0.5,
      width: 130,
      height: 130,
      gameRoute: '/kaleidoscope',
      animationType: AnimationType.scale,
    ),
    GameObject(
      id: 'game4',
      name: 'Memory Game',
      imagePath: 'assets/images/game4.png',
      soundPath: 'assets/music/back_4.mp3',
      x: 0.3,
      y: 0.7,
      width: 110,
      height: 110,
      gameRoute: '/game4',
      animationType: AnimationType.move,
    ),
    GameObject(
      id: 'game5',
      name: 'Action Game',
      imagePath: 'assets/images/game5.png',
      soundPath: 'assets/music/back_5.mp3',
      x: 0.7,
      y: 0.75,
      width: 115,
      height: 115,
      gameRoute: '/game5',
      animationType: AnimationType.bounce,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _initBackgroundAnimation();
    _startBackgroundMusic();
  }

  void _initBackgroundAnimation() {
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    _backgroundController.repeat();
  }

  void _startBackgroundMusic() {
    // Implement background music start
    // context.read<AudioProvider>().playBackgroundMusic('assets/music/main_theme.mp3');
  }

  void _launchGame(GameObject gameObject) {
    // Play click sound
    // context.read<AudioProvider>().playSoundEffect(gameObject.soundPath);
    // Check for Numbers Game
    if (gameObject.gameRoute == '/numbers') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const NumbersGame()),
      );
      return;
    } else if (gameObject.gameRoute == '/colors') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ColorsGame()),
      );
      return;
    } else if (gameObject.gameRoute == '/kaleidoscope') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const KaleidoscopeGame()),
      );
      return;
    } else {
      // Navigate to other games
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => GameTemplate(
            gameName: gameObject.name,
            backgroundImage: gameObject.imagePath,
            gameRoute: gameObject.gameRoute,
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1.0, 0.0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              )),
              child: child,
            );
          },
          transitionDuration: const Duration(milliseconds: 600),
        ),
      );
    }
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    // Optional: stop music when leaving main page
    context.read<AudioProvider>().stopBackgroundMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF0f0c29),
              const Color(0xFF302b63),
              const Color(0xFF24243e),
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Animated background
            _buildAnimatedBackground(),

            // Background image overlay
            Positioned.fill(
              child: Opacity(
                opacity: 0.3,
                child: Image.asset(
                  'assets/images/main_background.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.shrink(),
                ),
              ),
            ),

            // Game objects
            ...gameObjects.map((gameObject) => GameObjectWidget(
                  gameObject: gameObject,
                  screenSize: screenSize,
                  onTap: () => _launchGame(gameObject),
                  controller: _backgroundController,
                )),

            // Audio control
            Positioned(
              right: 20,
              top: 20,
              child: const AudioControl(),
            ),

            // Menu button (optional - for returning from somewhere)
            Positioned(
              left: 20,
              top: 20,
              child: Text(
                'MAIN MENU',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 14,
                  letterSpacing: 2,
                ),
              ),
            ),

            // Decorative particles
            ...List.generate(20, (index) => _buildParticle(index)),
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
          painter: BackgroundPatternPainter(
            animationValue: _backgroundController.value,
          ),
          size: Size.infinite,
        );
      },
    );
  }

  Widget _buildParticle(int index) {
    return TweenAnimationBuilder(
      duration: Duration(seconds: 3 + (index % 5)),
      tween: Tween<double>(begin: 0, end: 1),
      builder: (context, value, child) {
        return Positioned(
          left: MediaQuery.of(context).size.width * ((index * 0.05) % 1),
          top: MediaQuery.of(context).size.height * value,
          child: Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.3 * (1 - value)),
            ),
          ),
        );
      },
    );
  }
}

// Custom painter for animated background pattern
class BackgroundPatternPainter extends CustomPainter {
  final double animationValue;

  BackgroundPatternPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Draw animated circles
    for (int i = 0; i < 5; i++) {
      final radius = 100 + i * 80 + (animationValue * 20);
      final offset = Offset(
        size.width * (0.2 + i * 0.15),
        size.height * (0.3 + (i % 2) * 0.4),
      );
      canvas.drawCircle(offset, radius, paint);
    }

    // Draw animated lines
    for (int i = 0; i < 10; i++) {
      final x = size.width * ((i * 0.1 + animationValue) % 1);
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant BackgroundPatternPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
