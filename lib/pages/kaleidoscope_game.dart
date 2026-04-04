import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:provider/provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'dart:io';
import '../providers/audio_provider.dart';
import '../widgets/audio_control.dart';
import '../widgets/kaleidoscope_painter.dart';
import 'main_page.dart';

class KaleidoscopeGame extends StatefulWidget {
  const KaleidoscopeGame({super.key});

  @override
  State<KaleidoscopeGame> createState() => _KaleidoscopeGameState();
}

class _KaleidoscopeGameState extends State<KaleidoscopeGame>
    with TickerProviderStateMixin {

  // Animation controllers
  late AnimationController _rotationController;
  late AnimationController _pulseController;
  
  // Kaleidoscope state
  int _symmetrySegments = 3; // 3, 4, or 6 segments
  double _rotationAngle = 0.0;
  double _zoomLevel = 1.0;
  int _currentShapeSet = 0;
  int _currentColorPalette = 0;
  
  // Pattern elements
  List<KaleidoElement> _elements = [];
  
  // Gesture state
  double _lastScale = 1.0;
  double _lastRotation = 0.0;
  DateTime? _lastTapTime;
  
  // Accelerometer for shake detection
  StreamSubscription? _accelerometerSubscription;
  DateTime _lastShakeTime = DateTime.now();
  static const _shakeThreshold = 15.0; // Sensitivity
  
  // Auto-change mode
  Timer? _autoChangeTimer;
  bool _autoChangeEnabled = false;
  int _autoChangeInterval = 5; // seconds
  
  // Audio
  bool _isSoundEnabled = true;
  
  // UI state
  bool _showSettings = false;
  bool _showPalette = false;
  
  // Shape sets
  final List<ShapeSet> _shapeSets = [
    ShapeSet('Geometric', [ShapeType.circle, ShapeType.triangle, ShapeType.rhombus, ShapeType.square]),
    ShapeSet('Hearts & Stars', [ShapeType.heart, ShapeType.star, ShapeType.diamond]),
    ShapeSet('Nature', [ShapeType.leaf, ShapeType.flower, ShapeType.snowflake]),
    ShapeSet('Animals', [ShapeType.butterfly, ShapeType.fish, ShapeType.bird]),
    ShapeSet('Mixed', [ShapeType.circle, ShapeType.triangle, ShapeType.heart, ShapeType.star, ShapeType.diamond]),
  ];
  
  // Color palettes
  final List<ColorPalette> _colorPalettes = [
    ColorPalette('Bright', [Colors.red, Colors.blue, Colors.green, Colors.yellow, Colors.purple, Colors.orange]),
    ColorPalette('Pastel', [Color(0xFFFFB3BA), Color(0xFFBAE1FF), Color(0xFFBAFFBA), Color(0xFFFFFFBA), Color(0xFFE1BAFF), Color(0xFFFFE1BA)]),
    ColorPalette('Neon', [Color(0xFFFF00FF), Color(0xFF00FFFF), Color(0xFF00FF00), Color(0xFFFFFF00), Color(0xFFFF0080), Color(0xFF8000FF)]),
    ColorPalette('Winter', [Colors.white, Color(0xFFADD8E6), Color(0xFFB0E0E6), Color(0xFF4682B4), Color(0xFF708090), Color(0xFFE0FFFF)]),
    ColorPalette('Summer', [Colors.orange, Colors.yellow, Colors.red, Colors.pink, Colors.purple, Colors.cyan]),
    ColorPalette('Rainbow', [Colors.red, Colors.orange, Colors.yellow, Colors.green, Colors.blue, Colors.purple]),
  ];

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _generateRandomPattern();
    _startRotationAnimation();
    _initAccelerometer();
    _startBackgroundMusic();
  }

  void _initAnimations() {
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    );
    _rotationController.repeat();
    
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseController.repeat(reverse: true);
  }

  void _startRotationAnimation() {
    // Smooth continuous rotation
    _rotationController.addListener(() {
      if (mounted) {
        setState(() {
          _rotationAngle = _rotationController.value * 2 * math.pi;
        });
      }
    });
  }

  void _initAccelerometer() {
    // Listen to accelerometer for shake detection
    _accelerometerSubscription = accelerometerEvents.listen((AccelerometerEvent event) {
      final force = math.sqrt(
        event.x * event.x + 
        event.y * event.y + 
        event.z * event.z,
      );
      
      final now = DateTime.now();
      if (force > _shakeThreshold && 
          now.difference(_lastShakeTime).inMilliseconds > 1000) {
        _lastShakeTime = now;
        _onShake();
      }
    });
  }

  void _startBackgroundMusic() {
    if (_isSoundEnabled) {
      context.read<AudioProvider>().playBackgroundMusic('assets/music/kaleidoscope_theme.mp3');
    }
  }

  void _generateRandomPattern() {
    final random = math.Random();
    final elementCount = 15 + random.nextInt(10); // 15-25 elements
    
    setState(() {
      _elements = List.generate(elementCount, (index) {
        final shapeSet = _shapeSets[_currentShapeSet];
        final palette = _colorPalettes[_currentColorPalette];
        
        return KaleidoElement(
          shape: shapeSet.shapes[random.nextInt(shapeSet.shapes.length)],
          color: palette.colors[random.nextInt(palette.colors.length)],
          size: 20 + random.nextDouble() * 40,
          x: (random.nextDouble() - 0.5) * 2, // -1 to 1
          y: (random.nextDouble() - 0.5) * 2, // -1 to 1
          rotation: random.nextDouble() * 2 * math.pi,
          opacity: 0.6 + random.nextDouble() * 0.4,
        );
      });
    });
    
    // Play sound effect
    if (_isSoundEnabled) {
      context.read<AudioProvider>().playSoundEffect('assets/sounds/kaleido_change.mp3');
    }
  }

  void _onShake() {
    HapticFeedback.heavyImpact();
    _generateRandomPattern();
    
    // Show feedback
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✨ New pattern!'),
          duration: const Duration(milliseconds: 800),
          backgroundColor: Colors.purple.withOpacity(0.8),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    setState(() {
      _zoomLevel = (_lastScale * details.scale).clamp(0.5, 3.0);
    });
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    _lastScale = _zoomLevel;
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    setState(() {
      _rotationAngle += details.delta.dx * 0.01;
    });
  }

  void _onScreenTap() {
    // Cycle through shape sets on tap
    final now = DateTime.now();
    if (_lastTapTime != null && 
        now.difference(_lastTapTime!).inMilliseconds < 300) {
      return; // Debounce
    }
    _lastTapTime = now;
    
    setState(() {
      _currentShapeSet = (_currentShapeSet + 1) % _shapeSets.length;
    });
    
    _generateRandomPattern();
    
    // Voice feedback
    _announceShapeSet();
  }

  void _announceShapeSet() {
    // Optional TTS feedback
    // FlutterTts tts = FlutterTts();
    // tts.speak(_shapeSets[_currentShapeSet].name);
  }

  void _toggleAutoChange() {
    setState(() {
      _autoChangeEnabled = !_autoChangeEnabled;
    });
    
    if (_autoChangeEnabled) {
      _autoChangeTimer = Timer.periodic(
        Duration(seconds: _autoChangeInterval),
        (_) => _generateRandomPattern(),
      );
    } else {
      _autoChangeTimer?.cancel();
    }
  }

  void _changeSymmetry() {
    setState(() {
      if (_symmetrySegments == 3) {
        _symmetrySegments = 4;
      } else if (_symmetrySegments == 4) {
        _symmetrySegments = 6;
      } else {
        _symmetrySegments = 3;
      }
    });
    
    if (_isSoundEnabled) {
      context.read<AudioProvider>().playSoundEffect('assets/sounds/kaleido_click.mp3');
    }
  }

  void _returnToMenu() {
    _accelerometerSubscription?.cancel();
    _autoChangeTimer?.cancel();
    _rotationController.dispose();
    _pulseController.dispose();
    context.read<AudioProvider>().stopBackgroundMusic();
    
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const MainPage()),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    _autoChangeTimer?.cancel();
    _rotationController.dispose();
    _pulseController.dispose();
    context.read<AudioProvider>().stopBackgroundMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final minDimension = screenSize.shortestSide;
    final kaleidoRadius = minDimension * 0.35;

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
            // Background decorative elements
            _buildBackgroundDecorations(),
            
            // Main kaleidoscope area
            Center(
              child: GestureDetector(
                onTap: _onScreenTap,
    onPanUpdate: _handlePanUpdate,
    onScaleUpdate: _handleScaleUpdate,
    onScaleEnd: _handleScaleEnd,
    child:Container(
                    width: kaleidoRadius * 2,
                    height: kaleidoRadius * 2,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.5),
                        width: 8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.3),
                          blurRadius: 30,
                          spreadRadius: 10,
                        ),
                        BoxShadow(
                          color: Colors.purple.withOpacity(0.3),
                          blurRadius: 50,
                          spreadRadius: 20,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_rotationController, _pulseController]),
                        builder: (context, child) {
                          return Transform.scale(
                            scale: _zoomLevel * (1 + _pulseController.value * 0.05),
                            child: Transform.rotate(
                              angle: _rotationAngle,
                              child: CustomPaint(
                                size: Size(kaleidoRadius * 2, kaleidoRadius * 2),
                                painter: KaleidoscopePainter(
                                  elements: _elements,
                                  segments: _symmetrySegments,
                                  radius: kaleidoRadius,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              ),
            ),
            
            // Kaleidoscope frame/decorative tube
            Center(
              child: Container(
                width: kaleidoRadius * 2 + 40,
                height: kaleidoRadius * 2 + 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.amber.withOpacity(0.6),
                    width: 15,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withOpacity(0.4),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
              ),
            ),
            
            // Title
            Positioned(
              top: 20,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(color: Colors.white38),
                  ),
                  child: const Text(
                    '🎨 Kaleidoscope',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
            ),
            
            // Right panel controls
            Positioned(
              right: 20,
              top: MediaQuery.of(context).padding.top + 100,
              child: Column(
                children: [
                  _buildControlButton(
                    icon: Icons.shuffle,
                    label: 'Shake',
                    color: Colors.pink,
                    onTap: _onShake,
                  ),
                  const SizedBox(height: 15),
                  _buildControlButton(
                    icon: Icons.auto_awesome,
                    label: 'Change',
                    color: Colors.blue,
                    onTap: _generateRandomPattern,
                  ),
                  const SizedBox(height: 15),
                  _buildControlButton(
                    icon: Icons.palette,
                    label: 'Colors',
                    color: Colors.orange,
                    onTap: () => setState(() => _showPalette = !_showPalette),
                  ),
                  const SizedBox(height: 15),
                  _buildControlButton(
                    icon: Icons.settings,
                    label: 'Settings',
                    color: Colors.purple,
                    onTap: () => setState(() => _showSettings = !_showSettings),
                  ),
                ],
              ),
            ),
            
            // Left panel - Info
            Positioned(
              left: 20,
              top: MediaQuery.of(context).padding.top + 100,
              child: Column(
                children: [
                  _buildInfoCard('Segments: $_symmetrySegments', Icons.hexagon),
                  const SizedBox(height: 10),
                  _buildInfoCard('Shapes: ${_shapeSets[_currentShapeSet].name}', Icons.category),
                  const SizedBox(height: 10),
                  _buildInfoCard('Colors: ${_colorPalettes[_currentColorPalette].name}', Icons.color_lens),
                  const SizedBox(height: 10),
                  _buildInfoCard('Zoom: ${(_zoomLevel * 100).toInt()}%', Icons.zoom_in),
                ],
              ),
            ),
            
            // Bottom controls
            Positioned(
              left: 20,
              bottom: 20,
              child: GestureDetector(
                onTap: _returnToMenu,
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.white38),
                  ),
                  child: const Icon(
                    Icons.menu,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ),
            
            // Audio control
            Positioned(
              right: 20,
              bottom: 20,
              child: AudioControl(),
            ),
            
            // Settings panel
            if (_showSettings) _buildSettingsPanel(),
            
            // Palette selector
            if (_showPalette) _buildPalettePanel(),
            
            // Instructions overlay (first time)
            _buildInstructionsOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 70,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.7),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white38),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.4),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsPanel() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _showSettings = false),
        child: Container(
          color: Colors.black54,
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: Container(
                width: 350,
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: const Color(0xFF1a1a2e),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: Colors.purple.withOpacity(0.5)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '⚙️ Settings',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 25),
                    
                    // Symmetry segments
                    _buildSettingRow(
                      'Symmetry Segments',
                      Row(
                        children: [
                          _buildSegmentButton(3),
                          const SizedBox(width: 10),
                          _buildSegmentButton(4),
                          const SizedBox(width: 10),
                          _buildSegmentButton(6),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // Auto-change toggle
                    _buildSettingRow(
                      'Auto-Change',
                      Switch(
                        value: _autoChangeEnabled,
                        onChanged: (_) => _toggleAutoChange(),
                        activeColor: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // Sound toggle
                    _buildSettingRow(
                      'Sound',
                      Switch(
                        value: _isSoundEnabled,
                        onChanged: (value) => setState(() => _isSoundEnabled = value),
                        activeColor: Colors.green,
                      ),
                    ),
                    
                    const SizedBox(height: 25),
                    ElevatedButton(
                      onPressed: () => setState(() => _showSettings = false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(fontSize: 18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentButton(int segments) {
    final isSelected = _symmetrySegments == segments;
    return GestureDetector(
      onTap: () => setState(() => _symmetrySegments = segments),
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: isSelected ? Colors.purple : Colors.white24,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white38,
            width: 2,
          ),
        ),
        child: Center(
          child: Text(
            '$segments',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingRow(String label, Widget control) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
          ),
        ),
        control,
      ],
    );
  }

  Widget _buildPalettePanel() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _showPalette = false),
        child: Container(
          color: Colors.black54,
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: Container(
                width: 400,
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: const Color(0xFF1a1a2e),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: Colors.orange.withOpacity(0.5)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '🎨 Color Palettes',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // Palette grid
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: List.generate(_colorPalettes.length, (index) {
                        final palette = _colorPalettes[index];
                        final isSelected = _currentColorPalette == index;
                        return GestureDetector(
                          onTap: () {
                            setState(() => _currentColorPalette = index);
                            _generateRandomPattern();
                          },
                          child: Container(
                            width: 80,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.white24 : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? Colors.orange : Colors.white38,
                                width: 2,
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                  children: palette.colors.take(3).map((color) {
                                    return Container(
                                      width: 20,
                                      height: 20,
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 1),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  palette.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                    
                    const SizedBox(height: 25),
                    ElevatedButton(
                      onPressed: () => setState(() => _showPalette = false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(fontSize: 18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInstructionsOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: 0.0, // Show only first time or on help tap
          duration: const Duration(milliseconds: 500),
          child: Container(
            color: Colors.black54,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '🎨 How to Play',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.purple,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildInstructionItem('👆 Tap', 'Change shapes'),
                    _buildInstructionItem('👉 Swipe', 'Rotate pattern'),
                    _buildInstructionItem('🤏 Pinch', 'Zoom in/out'),
                    _buildInstructionItem('📱 Shake', 'New pattern'),
                    const SizedBox(height: 20),
                    const Text(
                      'Create beautiful patterns!',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInstructionItem(String icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 15),
          Text(text, style: const TextStyle(fontSize: 18)),
        ],
      ),
    );
  }

  Widget _buildBackgroundDecorations() {
    return AnimatedBuilder(
      animation: _rotationController,
      builder: (context, child) {
        return Stack(
          children: List.generate(8, (index) {
            final angle = (index / 8) * 2 * math.pi + _rotationController.value * 0.2;
            final x = MediaQuery.of(context).size.width * 0.5 + 
                      math.cos(angle) * 300;
            final y = MediaQuery.of(context).size.height * 0.5 + 
                      math.sin(angle) * 300;
            
            return Positioned(
              left: x - 25,
              top: y - 25,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _colorPalettes[_currentColorPalette]
                      .colors[index % 6]
                      .withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

// Models
class ShapeSet {
  final String name;
  final List<ShapeType> shapes;
  
  ShapeSet(this.name, this.shapes);
}

class ColorPalette {
  final String name;
  final List<Color> colors;
  
  ColorPalette(this.name, this.colors);
}

enum ShapeType {
  circle,
  triangle,
  square,
  rhombus,
  heart,
  star,
  diamond,
  leaf,
  flower,
  snowflake,
  butterfly,
  fish,
  bird,
}

class KaleidoElement {
  final ShapeType shape;
  final Color color;
  final double size;
  final double x;
  final double y;
  final double rotation;
  final double opacity;
  
  KaleidoElement({
    required this.shape,
    required this.color,
    required this.size,
    required this.x,
    required this.y,
    required this.rotation,
    required this.opacity,
  });
}