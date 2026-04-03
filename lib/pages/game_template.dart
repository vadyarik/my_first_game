import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../widgets/audio_control.dart';
import '../providers/audio_provider.dart';
import '../widgets/audio_control.dart';
import 'main_page.dart';
import 'package:provider/provider.dart';

class GameTemplate extends StatefulWidget {
  final String gameName;
  final String backgroundImage;
  final String gameRoute;

  const GameTemplate({
    super.key,
    required this.gameName,
    required this.backgroundImage,
    required this.gameRoute,
  });

  @override
  State<GameTemplate> createState() => _GameTemplateState();
}

class _GameTemplateState extends State<GameTemplate>
    with TickerProviderStateMixin {  // ✅ FIXED
  late AnimationController _animationController;
  late AnimationController _backgroundController;
  bool _isGameActive = true;
  int _score = 0;
  int _seconds = 0;

  final List<Map<String, dynamic>> interactiveObjects = [
    {
      'id': 'obj1',
      'name': 'Object 1',
      'imagePath': 'assets/images/obj1.png',
      'soundPath': 'assets/sounds/obj1.mp3',
      'x': 0.2,
      'y': 0.3,
      'width': 80.0,
      'height': 80.0,
      'animationType': 'bounce',
    },
    {
      'id': 'obj2',
      'name': 'Object 2',
      'imagePath': 'assets/images/obj2.png',
      'soundPath': 'assets/sounds/obj2.mp3',
      'x': 0.5,
      'y': 0.5,
      'width': 100.0,
      'height': 100.0,
      'animationType': 'rotate',
    },
    {
      'id': 'obj3',
      'name': 'Object 3',
      'imagePath': 'assets/images/obj3.png',
      'soundPath': 'assets/sounds/obj3.mp3',
      'x': 0.75,
      'y': 0.35,
      'width': 90.0,
      'height': 90.0,
      'animationType': 'scale',
    },
  ];

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _startTimer();
    _startBackgroundMusic();
  }

  void _initAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    );
    _backgroundController.repeat();
  }

  void _startTimer() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted && _isGameActive) {
        setState(() => _seconds++);
        _startTimer();
      }
    });
  }

  void _startBackgroundMusic() {
     context.read<AudioProvider>().playBackgroundMusic('assets/music/back_2.mp3');
  }

  void _handleObjectTap(Map<String, dynamic> obj) {
    if (!_isGameActive) return;

    // context.read<AudioProvider>().playSoundEffect(obj['soundPath']);

    _animationController.forward().then((_) {
      _animationController.reverse();
    });

    _executeGameAction(obj);
  }

  void _executeGameAction(Map<String, dynamic> obj) {
    setState(() {
      _score += 10;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${obj['name']} activated! +10 points'),
        duration: const Duration(milliseconds: 800),
        backgroundColor: Colors.green.withOpacity(0.8),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _returnToMenu() {
    Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (context) => const MainPage()),
    (route) => false,  // Remove all previous routes
  );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _backgroundController.dispose();
    super.dispose();
  }

  String _formatTime(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1a1a2e),
              Color(0xFF16213e),
              Color(0xFF0f3460),
            ],
          ),
        ),
        child: Stack(
          children: [
            _buildAnimatedBackground(),
            
            Positioned.fill(
              child: Opacity(
                opacity: 0.4,
                child: Image.asset(
                  widget.backgroundImage,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.shrink(),
                ),
              ),
            ),
            
            Positioned(
              left: 20,
              top: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                ),
                child: Text(
                  widget.gameName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
            
            Positioned(
              left: 20,
              bottom: 20,
              child: _buildReturnButton(),
            ),
            
            Positioned(
              right: 20,
              bottom: 20,
              child: const AudioControl(),
            ),
            
            ...interactiveObjects.map((obj) => _buildGameObject(obj, screenSize)),
            
            Positioned(
              right: 20,
              top: 20,
              child: _buildGameUI(),
            ),
            
            ...List.generate(15, (index) => _buildGameParticle(index, screenSize)),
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
          painter: GameBackgroundPainter(
            animationValue: _backgroundController.value,
          ),
          size: Size.infinite,
        );
      },
    );
  }

  Widget _buildGameObject(Map<String, dynamic> obj, Size screenSize) {
    final positionX = screenSize.width * obj['x'];
    final positionY = screenSize.height * obj['y'];

    return Positioned(
      left: positionX - obj['width'] / 2,
      top: positionY - obj['height'] / 2,
      child: GestureDetector(
        onTap: () => _handleObjectTap(obj),
        child: AnimatedBuilder(
          animation: _backgroundController,
          builder: (context, child) {
            final scale = 1 + (math.sin(_backgroundController.value * 2 * math.pi) * 0.05);
            return Transform.scale(
              scale: scale,
              child: Container(
                width: obj['width'],
                height: obj['height'],
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withOpacity(0.3),
                      blurRadius: 15,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image.asset(
                    obj['imagePath'],
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFe94560), Color(0xFFff6b6b)],
                          ),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Center(
                          child: Text(
                            obj['name'][0],
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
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

  Widget _buildGameUI() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star, color: Colors.amber, size: 24),
          const SizedBox(width: 10),
          Text(
            '$_score',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 20),
          const Icon(Icons.timer, color: Colors.blue, size: 24),
          const SizedBox(width: 10),
          Text(
            _formatTime(_seconds),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameParticle(int index, Size screenSize) {
    return TweenAnimationBuilder(
      duration: Duration(seconds: 2 + (index % 3)),
      tween: Tween<double>(begin: 0, end: 1),
      builder: (context, value, child) {
        return Positioned(
          left: screenSize.width * ((index * 0.07) % 1),
          top: screenSize.height * value,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.cyan.withOpacity(0.4 * (1 - value)),
            ),
          ),
        );
      },
    );
  }
}

class GameBackgroundPainter extends CustomPainter {
  final double animationValue;

  GameBackgroundPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.cyan.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (int i = 0; i < 20; i++) {
      final x = size.width * ((i * 0.05 + animationValue) % 1);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    final wavePaint = Paint()
      ..color = Colors.purple.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    for (int i = 0; i < 3; i++) {
      final path = Path();
      final yOffset = size.height * (0.3 + i * 0.2);
      path.moveTo(0, yOffset);
      
      for (double x = 0; x < size.width; x += 10) {
        final y = yOffset + 
                  math.sin((x * 0.02) + (animationValue * 6.28) + (i * 2)) * 30;
        path.lineTo(x, y);
      }
      
      canvas.drawPath(path, wavePaint);
    }
  }

  @override
  bool shouldRepaint(covariant GameBackgroundPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}