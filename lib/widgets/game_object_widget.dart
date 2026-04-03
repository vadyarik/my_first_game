import 'dart:math';

import 'package:flutter/material.dart';
import '../models/game_object.dart';

class GameObjectWidget extends StatefulWidget {
  final GameObject gameObject;
  final Size screenSize;
  final VoidCallback onTap;
  final AnimationController controller;
  final bool isInteractive;

  const GameObjectWidget({
    super.key,
    required this.gameObject,
    required this.screenSize,
    required this.onTap,
    required this.controller,
    this.isInteractive = false,
  });

  @override
  State<GameObjectWidget> createState() => _GameObjectWidgetState();
}

class _GameObjectWidgetState extends State<GameObjectWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _localController;
  late Animation<double> _animation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _initAnimation();
  }

  void _initAnimation() {
    _localController = AnimationController(
      vsync: this,
      duration: widget.gameObject.animationDuration,
    );

    switch (widget.gameObject.animationType) {
      case AnimationType.bounce:
        _animation = Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(
            parent: _localController,
            curve: Curves.elasticInOut,
          ),
        );
        break;
      case AnimationType.rotate:
        _animation = Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(
            parent: _localController,
            curve: Curves.linear,
          ),
        );
        break;
      case AnimationType.scale:
        _animation = Tween<double>(begin: 0.8, end: 1.2).animate(
          CurvedAnimation(
            parent: _localController,
            curve: Curves.easeInOut,
          ),
        );
        break;
      case AnimationType.fade:
        _animation = Tween<double>(begin: 0.5, end: 1).animate(
          CurvedAnimation(
            parent: _localController,
            curve: Curves.easeIn,
          ),
        );
        break;
      case AnimationType.move:
        _animation = Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(
            parent: _localController,
            curve: Curves.easeInOut,
          ),
        );
        break;
    }

    _localController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _localController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final positionX = widget.screenSize.width * widget.gameObject.x;
    final positionY = widget.screenSize.height * widget.gameObject.y;

    return Positioned(
      left: positionX - widget.gameObject.width / 2,
      top: positionY - widget.gameObject.height / 2,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedBuilder(
          animation: widget.isInteractive 
              ? _localController 
              : Listenable.merge([_localController, widget.controller]),
          builder: (context, child) {
            return Transform.scale(
              scale: _isPressed ? 0.9 : _getAnimationValue(),
              child: Transform.rotate(
                angle: widget.gameObject.animationType == AnimationType.rotate
                    ? _animation.value * 2 * 3.14159
                    : 0,
                child: Container(
                  width: widget.gameObject.width,
                  height: widget.gameObject.height,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(_isPressed ? 0.5 : 0.3),
                        blurRadius: _isPressed ? 20 : 15,
                        spreadRadius: _isPressed ? 5 : 2,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Image.asset(
                      widget.gameObject.imagePath,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.purple.withOpacity(0.7),
                                Colors.blue.withOpacity(0.7),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Center(
                            child: Text(
                              widget.gameObject.name[0],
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
              ),
            );
          },
        ),
      ),
    );
  }

  double _getAnimationValue() {
    switch (widget.gameObject.animationType) {
      case AnimationType.scale:
        return _animation.value;
      case AnimationType.bounce:
        return 1 + (_animation.value * 0.1);
      default:
        return 1 + (sin(_localController.value * 2 * 3.14159) * 0.05);
    }
  }
}