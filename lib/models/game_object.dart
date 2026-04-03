import 'package:flutter/material.dart';

class GameObject {
  final String id;
  final String name;
  final String imagePath;
  final String soundPath;
  final double x; // Position X (0.0 to 1.0)
  final double y; // Position Y (0.0 to 1.0)
  final double width;
  final double height;
  final String gameRoute;
  final AnimationType animationType;
  final Duration animationDuration;

  GameObject({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.soundPath,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.gameRoute,
    this.animationType = AnimationType.bounce,
    this.animationDuration = const Duration(seconds: 2),
  });
}

enum AnimationType {
  bounce,
  rotate,
  scale,
  fade,
  move,
}