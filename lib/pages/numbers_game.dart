import 'dart:async';

import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import '../providers/audio_provider.dart';
import '../widgets/audio_control.dart';
import 'main_page.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_tts/flutter_tts.dart';

final FlutterTts _flutterTts = FlutterTts();

class NumbersGame extends StatefulWidget {
  const NumbersGame({super.key});

  @override
  State<NumbersGame> createState() => _NumbersGameState();
}

class _NumbersGameState extends State<NumbersGame>
    with TickerProviderStateMixin {
  late AnimationController _backgroundController;
  late AnimationController _celebrationController;
  bool _isGameComplete = false;
  int _score = 0;
  int _moves = 0;
  int _startTime = 0;
  int _currentTime = 0;
  Timer? _timer;

// Numbers 0-9 with different shapes and colors
  final List<NumberItem> numberItems = [
    NumberItem(0, Colors.red, Icons.circle),
    NumberItem(1, Colors.blue, Icons.rectangle),
    NumberItem(2, Colors.green, Icons.star),
    NumberItem(3, Colors.orange, Icons.hexagon),
    NumberItem(4, Colors.purple, Icons.play_arrow),
    NumberItem(5, Colors.pink, Icons.cloud),
    NumberItem(6, Colors.teal, Icons.brightness_6),
    NumberItem(7, Colors.brown, Icons.stop),
    NumberItem(8, Colors.indigo, Icons.diamond),
    NumberItem(9, Colors.cyan, Icons.favorite),
  ];

  // Dice positions (draggable items)
  List<DiceItem> diceItems = [];

  // Target slots (0-9 order)
  final List<SlotItem> targetSlots = List.generate(
    10,
    (index) => SlotItem(index, null),
  );

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _initializeDice();
    _startTimer();
    _startBackgroundMusic();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _preloadSounds();
    });
  }

  void _initAnimations() {
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    _backgroundController.repeat();

    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  Future<void> _preloadSounds() async {
    try {
      final audioProvider = context.read<AudioProvider>();

      // Preload frequently used sounds
      // This triggers caching in audioplayers
      // await audioProvider.playSoundEffect('assets/sounds/pop.mp3');
      //   await audioProvider.playSoundEffect('assets/sounds/click.mp3');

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

  void _initializeDice() {
    // Shuffle dice for initial random positions
    final shuffledNumbers = List.generate(10, (i) => i)..shuffle(math.Random());

    diceItems = shuffledNumbers.map((number) {
      final numberItem = numberItems.firstWhere((n) => n.number == number);
      return DiceItem(
        number: number,
        color: numberItem.color,
        icon: numberItem.icon,
        initialX: math.Random().nextDouble() * 0.6 + 0.2, // 20%-80% of screen
        initialY: math.Random().nextDouble() * 0.4 + 0.1, // 10%-50% of screen
      );
    }).toList();
  }

  void _startTimer() {
    _startTime = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && !_isGameComplete) {
        setState(() {
          _currentTime =
              DateTime.now().millisecondsSinceEpoch ~/ 1000 - _startTime;
        });
      } else {
        timer.cancel();
      }
    });
  }

  void _startBackgroundMusic() {
    context
        .read<AudioProvider>()
        .playBackgroundMusic('assets/music/back_3.mp3');
  }

  Future<void> _playNumberSound(int number) async {
    try {
      // Try to play number sound
      // context.read<AudioProvider>().playSoundEffect('assets/sounds/numbers/$number.mp3');

      // Fallback: Use text-to-speech if available
      // Uncomment if using flutter_tts package
      // FlutterTts flutterTts = FlutterTts();
      // flutterTts.speak(number.toString());
      await _flutterTts.setLanguage("ru-RU");
      await _flutterTts.setPitch(1.2);
      await _flutterTts.speak(number.toString());
      debugPrint('Playing sound for number: $number');
    } catch (e) {
      // Don't crash if sound file is missing
      debugPrint('Sound file not found for number $number: $e');

      // Show visual feedback instead
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Number $number'),
          duration: const Duration(milliseconds: 500),
          backgroundColor: Colors.blue.withOpacity(0.8),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _onDiceDropped(int diceNumber, int slotIndex) {
    if (_isGameComplete) return;

    setState(() {
      _moves++;

      // Update slot with dice
      targetSlots[slotIndex] = SlotItem(slotIndex, diceNumber);

      // Remove dice from draggable list
      diceItems.removeWhere((dice) => dice.number == diceNumber);
    });

    // Play sound for the number
    _playNumberSound(diceNumber);

    // Check if correct position
    if (diceNumber != slotIndex) {
      // Wrong position - show feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Try again! $diceNumber goes in position $diceNumber'),
          duration: const Duration(milliseconds: 1500),
          backgroundColor: Colors.orange.withOpacity(0.8),
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Return dice to draggable area after delay
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted && !_isGameComplete) {
          setState(() {
            targetSlots[slotIndex] = SlotItem(slotIndex, null);
            final numberItem =
                numberItems.firstWhere((n) => n.number == diceNumber);
            diceItems.add(DiceItem(
              number: diceNumber,
              color: numberItem.color,
              icon: numberItem.icon,
              initialX: math.Random().nextDouble() * 0.6 + 0.2,
              initialY: math.Random().nextDouble() * 0.4 + 0.1,
            ));
          });
        }
      });
    } else {
      // Correct position - show positive feedback
      setState(() {
        _score += 10;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Correct! 🎉'),
          duration: const Duration(milliseconds: 800),
          backgroundColor: Colors.green.withOpacity(0.8),
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Check win condition
      _checkWinCondition();
    }
  }

  void _checkWinCondition() {
    final allCorrect =
        targetSlots.every((slot) => slot.filledNumber == slot.index);

    if (allCorrect && targetSlots.every((slot) => slot.filledNumber != null)) {
      _gameComplete();
    }
  }

  void _gameComplete() {
    setState(() {
      _isGameComplete = true;
    });

    _celebrationController.forward();
    _timer?.cancel();

    // Show victory dialog
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => _buildVictoryDialog(),
        );
      }
    });
  }

  void _restartGame() {
    setState(() {
      _isGameComplete = false;
      _score = 0;
      _moves = 0;
      _currentTime = 0;
      diceItems.clear();
      for (int i = 0; i < 10; i++) {
        targetSlots[i] = SlotItem(i, null);
      }
      _initializeDice();
    });
    _startTimer();
    _celebrationController.reset();
  }

  void _returnToMenu() {
    _timer?.cancel();
    // context.read<AudioProvider>().stopBackgroundMusic();
    context
        .read<AudioProvider>()
        .playBackgroundMusic('assets/music/back_4.mp3');

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const MainPage()),
      (route) => false, // Remove all previous routes
    );
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _celebrationController.dispose();
    _timer?.cancel();
    // context.read<AudioProvider>().stopBackgroundMusic();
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
    final slotWidth = (screenSize.width - 40) / 10 - 4;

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
            // Animated background
            _buildAnimatedBackground(),

            // Game title
            Positioned(
              left: 20,
              top: 20,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                ),
                child: const Text(
                  '🔢 Learn Numbers 0-9',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),

            // Stats
            Positioned(
              right: 20,
              top: 20,
              child: _buildGameStats(),
            ),

            // Draggable dice in play area
            ...diceItems.map((dice) => _buildDraggableDice(dice, screenSize)),

            /*// Number display area (top half)
            Positioned(
              left: 0,
              right: 0,
              top: 80,
              bottom: 120,
              child: _buildNumberDisplayArea(screenSize),
            ),*/

            // Target slots area (bottom)
            Positioned(
              left: 0,
              right: 0,
              bottom: 60,
              height: 100,
              child: _buildTargetSlotsArea(slotWidth),
            ),

            // Return button
            Positioned(
              left: 20,
              bottom: 20,
              child: _buildReturnButton(),
            ),

            // Audio control
            Positioned(
              right: 20,
              bottom: 20,
              child: const AudioControl(),
            ),

            // Celebration overlay
            if (_isGameComplete) _buildCelebrationOverlay(screenSize),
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
          painter: NumbersGameBackgroundPainter(
            animationValue: _backgroundController.value,
          ),
          size: Size.infinite,
        );
      },
    );
  }

  Widget _buildGameStats() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star, color: Colors.amber, size: 20),
          const SizedBox(width: 8),
          Text(
            '$_score',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 15),
          const Icon(Icons.swap_horiz, color: Colors.blue, size: 20),
          const SizedBox(width: 8),
          Text(
            '$_moves',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 15),
          const Icon(Icons.timer, color: Colors.green, size: 20),
          const SizedBox(width: 8),
          Text(
            _formatTime(_currentTime),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDraggableDice(DiceItem dice, Size screenSize) {
    return Positioned(
      left: screenSize.width * dice.initialX - 30,
      top: screenSize.height * dice.initialY - 30,
      child: Draggable<int>(
        data: dice.number,
        feedback: _buildDiceFeedback(dice),
        childWhenDragging: Opacity(
          opacity: 0.3,
          child: _buildDice(dice, 60),
        ),
        child: _buildDice(dice, 60),
      ),
    );
  }

  Widget _buildDiceFeedback(DiceItem dice) {
    return Container(
      width: 70,
      height: 70,
      decoration: BoxDecoration(
        color: dice.color.withOpacity(0.8),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: dice.color.withOpacity(0.5),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Center(
        child: Text(
          '${dice.number}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 36,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildDice(DiceItem dice, double size) {
    return GestureDetector(
      onTap: () => _playNumberSound(dice.number),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: dice.color,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: dice.color.withOpacity(0.5),
              blurRadius: 15,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Center(
          child: Text(
            '${dice.number}',
            style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumberDisplayArea(Size screenSize) {
    return Center(
      child: Wrap(
        spacing: 15,
        runSpacing: 15,
        alignment: WrapAlignment.center,
        runAlignment: WrapAlignment.center,
        children: numberItems.map((item) => _buildNumberCard(item)).toList(),
      ),
    );
  }

  Widget _buildNumberCard(NumberItem item) {
    return GestureDetector(
      onTap: () => _playNumberSound(item.number),
      child: Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          color: item.color.withOpacity(0.3),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: item.color, width: 2),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                item.icon,
                color: item.color,
                size: 25,
              ),
              const SizedBox(height: 5),
              Text(
                '${item.number}',
                style: TextStyle(
                  color: item.color,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTargetSlotsArea(double slotWidth) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(10, (index) {
          return DragTarget<int>(
            onWillAccept: (data) => true,
            onAccept: (diceNumber) => _onDiceDropped(diceNumber, index),
            builder: (context, candidateData, rejectedData) {
              final slot = targetSlots[index];
              return _buildTargetSlot(slot, slotWidth);
            },
          );
        }),
      ),
    );
  }

  Widget _buildTargetSlot(SlotItem slot, double width) {
    final isCorrect = slot.filledNumber == slot.index;
    final isFilled = slot.filledNumber != null;

    return Container(
      width: width,
      height: 70,
      decoration: BoxDecoration(
        color: isFilled
            ? (isCorrect
                ? Colors.green.withOpacity(0.3)
                : Colors.red.withOpacity(0.3))
            : Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isFilled
              ? (isCorrect ? Colors.green : Colors.red)
              : Colors.white38,
          width: 2,
        ),
      ),
      child: Center(
        child: slot.filledNumber != null
            ? Text(
                '${slot.filledNumber}',
                style: TextStyle(
                  color: isCorrect ? Colors.green : Colors.red,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              )
            : Text(
                '${slot.index}',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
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

  Widget _buildCelebrationOverlay(Size screenSize) {
    return AnimatedBuilder(
      animation: _celebrationController,
      builder: (context, child) {
        return Stack(
          children: [
            // Confetti
            ...List.generate(50, (index) {
              final progress = _celebrationController.value;
              return Positioned(
                left: math.Random().nextDouble() * screenSize.width,
                top: -progress * screenSize.height +
                    math.Random().nextDouble() * screenSize.height * 0.3,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.primaries[
                        math.Random().nextInt(Colors.primaries.length)],
                    shape: BoxShape.circle,
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildVictoryDialog() {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFe94560), Color(0xFFff6b6b)],
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '🎉',
              style: TextStyle(fontSize: 60),
            ),
            const SizedBox(height: 20),
            const Text(
              'Congratulations!',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),
            Text(
              'You learned numbers 0-9!',
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildStatItem('⭐', '$_score'),
                  _buildStatItem('🎲', '$_moves'),
                  _buildStatItem('⏱️', _formatTime(_currentTime)),
                ],
              ),
            ),
            const SizedBox(height: 25),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _restartGame();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 30, vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: const Text(
                    'Play Again',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _returnToMenu();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 30, vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                      side: const BorderSide(color: Colors.white, width: 2),
                    ),
                  ),
                  child: const Text(
                    'Menu',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String icon, String value) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 30)),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

// Models
class NumberItem {
  final int number;
  final Color color;
  final IconData icon;

  NumberItem(this.number, this.color, this.icon);
}

class DiceItem {
  final int number;
  final Color color;
  final IconData icon;
  final double initialX;
  final double initialY;

  DiceItem({
    required this.number,
    required this.color,
    required this.icon,
    required this.initialX,
    required this.initialY,
  });
}

class SlotItem {
  final int index;
  final int? filledNumber;

  SlotItem(this.index, this.filledNumber);
}

// Background painter
class NumbersGameBackgroundPainter extends CustomPainter {
  final double animationValue;

  NumbersGameBackgroundPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Draw animated numbers in background
    for (int i = 0; i < 10; i++) {
      final x = size.width * ((i * 0.1 + animationValue) % 1);
      final y = size.height * 0.5;

      canvas.drawText(
        TextSpan(
          text: '$i',
          style: TextStyle(
            fontSize: 80,
            color: Colors.white.withOpacity(0.03),
            fontWeight: FontWeight.bold,
          ),
        ),
        Offset(x, y),
      );
    }

    // Draw grid
    for (int i = 0; i < 15; i++) {
      final x = size.width * ((i * 0.07 + animationValue * 0.5) % 1);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant NumbersGameBackgroundPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}

// Extension to draw text on canvas
extension CanvasText on Canvas {
  void drawText(TextSpan text, Offset offset) {
    final textPainter = TextPainter(
      text: text,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(this, offset);
  }
}
