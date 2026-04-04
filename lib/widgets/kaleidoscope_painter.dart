import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../pages/kaleidoscope_game.dart';

class KaleidoscopePainter extends CustomPainter {
  final List<KaleidoElement> elements;
  final int segments;
  final double radius;
  
  KaleidoscopePainter({
    required this.elements,
    required this.segments,
    required this.radius,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size  .height / 2);
    final segmentAngle = 2 * math.pi / segments;
    
    // Draw each element with symmetry
    for (final element in elements) {
      for (int i = 0; i < segments; i++) {
        final angle = i * segmentAngle;
        
        // Calculate position with symmetry
        final x = center.dx + element.x * radius * math.cos(angle) - 
                  element.y * radius * math.sin(angle);
        final y = center.dy + element.x * radius * math.sin(angle) + 
                  element.y * radius * math.cos(angle);
        
        // Draw element
        _drawElement(canvas, Offset(x, y), element, element.rotation + angle);
        
        // Draw mirrored element (for true kaleidoscope effect)
        final mirrorAngle = -angle;
        final mirrorX = center.dx + element.x * radius * math.cos(mirrorAngle) - 
                        element.y * radius * math.sin(mirrorAngle);
        final mirrorY = center.dy + element.x * radius * math.sin(mirrorAngle) + 
                        element.y * radius * math.cos(mirrorAngle);
        
        _drawElement(canvas, Offset(mirrorX, mirrorY), element, -element.rotation + mirrorAngle);
      }
    }
    
    // Draw center decoration
    _drawCenterDecoration(canvas, center);
  }
  
  void _drawElement(Canvas canvas, Offset position, KaleidoElement element, double rotation) {
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(rotation);
    
    final paint = Paint()
      ..color = element.color.withOpacity(element.opacity)
      ..style = PaintingStyle.fill;
    
    final strokePaint = Paint()
      ..color = element.color.withOpacity(element.opacity * 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    
    final size = element.size;
    
    switch (element.shape) {
      case ShapeType.circle:
        canvas.drawCircle(Offset.zero, size / 2, paint);
        canvas.drawCircle(Offset.zero, size / 2, strokePaint);
        break;
        
      case ShapeType.triangle:
        _drawTriangle(canvas, size, paint, strokePaint);
        break;
        
      case ShapeType.square:
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: size, height: size), paint);
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: size, height: size), strokePaint);
        break;
        
      case ShapeType.rhombus:
        _drawRhombus(canvas, size, paint, strokePaint);
        break;
        
      case ShapeType.heart:
        _drawHeart(canvas, size, paint, strokePaint);
        break;
        
      case ShapeType.star:
        _drawStar(canvas, size, paint, strokePaint);
        break;
        
      case ShapeType.diamond:
        _drawDiamond(canvas, size, paint, strokePaint);
        break;
        
      case ShapeType.leaf:
        _drawLeaf(canvas, size, paint, strokePaint);
        break;
        
      case ShapeType.flower:
        _drawFlower(canvas, size, paint, strokePaint);
        break;
        
      case ShapeType.snowflake:
        _drawSnowflake(canvas, size, paint, strokePaint);
        break;
        
      case ShapeType.butterfly:
        _drawButterfly(canvas, size, paint, strokePaint);
        break;
        
      case ShapeType.fish:
        _drawFish(canvas, size, paint, strokePaint);
        break;
        
      case ShapeType.bird:
        _drawBird(canvas, size, paint, strokePaint);
        break;
    }
    
    // Add glass shine effect
    _drawGlassShine(canvas, size);
    
    canvas.restore();
  }
  
  void _drawTriangle(Canvas canvas, double size, Paint paint, Paint strokePaint) {
    final path = Path();
    path.moveTo(0, -size / 2);
    path.lineTo(size / 2, size / 2);
    path.lineTo(-size / 2, size / 2);
    path.close();
    canvas.drawPath(path, paint);
    canvas.drawPath(path, strokePaint);
  }
  
  void _drawRhombus(Canvas canvas, double size, Paint paint, Paint strokePaint) {
    final path = Path();
    path.moveTo(0, -size / 2);
    path.lineTo(size / 2, 0);
    path.lineTo(0, size / 2);
    path.lineTo(-size / 2, 0);
    path.close();
    canvas.drawPath(path, paint);
    canvas.drawPath(path, strokePaint);
  }
  
  void _drawHeart(Canvas canvas, double size, Paint paint, Paint strokePaint) {
    final path = Path();
    path.moveTo(0, size / 4);
    path.cubicTo(-size / 2, -size / 4, -size / 2, -size / 2, 0, -size / 6);
    path.cubicTo(size / 2, -size / 2, size / 2, -size / 4, 0, size / 4);
    canvas.drawPath(path, paint);
    canvas.drawPath(path, strokePaint);
  }
  
  void _drawStar(Canvas canvas, double size, Paint paint, Paint strokePaint) {
    final path = Path();
    final outerRadius = size / 2;
    final innerRadius = size / 4;
    
    for (int i = 0; i < 10; i++) {
      final radius = i.isEven ? outerRadius : innerRadius;
      final angle = (i * 36 / 180) * math.pi - math.pi / 2;
      final x = radius * math.cos(angle);
      final y = radius * math.sin(angle);
      
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
    canvas.drawPath(path, strokePaint);
  }
  
  void _drawDiamond(Canvas canvas, double size, Paint paint, Paint strokePaint) {
    final path = Path();
    path.moveTo(0, -size / 2);
    path.lineTo(size / 3, 0);
    path.lineTo(0, size / 2);
    path.lineTo(-size / 3, 0);
    path.close();
    canvas.drawPath(path, paint);
    canvas.drawPath(path, strokePaint);
  }
  
  void _drawLeaf(Canvas canvas, double size, Paint paint, Paint strokePaint) {
    final path = Path();
    path.moveTo(0, -size / 2);
    path.cubicTo(size / 2, -size / 4, size / 2, size / 4, 0, size / 2);
    path.cubicTo(-size / 2, size / 4, -size / 2, -size / 4, 0, -size / 2);
    canvas.drawPath(path, paint);
    canvas.drawPath(path, strokePaint);
  }
  
  void _drawFlower(Canvas canvas, double size, Paint paint, Paint strokePaint) {
    final center = Offset.zero;
    final petalSize = size / 3;
    
    for (int i = 0; i < 6; i++) {
      final angle = (i / 6) * 2 * math.pi;
      final x = center.dx + (size / 3) * math.cos(angle);
      final y = center.dy + (size / 3) * math.sin(angle);
      canvas.drawCircle(Offset(x, y), petalSize, paint);
      canvas.drawCircle(Offset(x, y), petalSize, strokePaint);
    }
    
    canvas.drawCircle(center, size / 4, paint);
  }
  
  void _drawSnowflake(Canvas canvas, double size, Paint paint, Paint strokePaint) {
    for (int i = 0; i < 6; i++) {
      final angle = (i / 6) * 2 * math.pi;
      final x1 = (size / 4) * math.cos(angle);
      final y1 = (size / 4) * math.sin(angle);
      final x2 = (size / 2) * math.cos(angle);
      final y2 = (size / 2) * math.sin(angle);
      
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), strokePaint);
      
      // Side branches
      final branchAngle1 = angle + math.pi / 6;
      final branchAngle2 = angle - math.pi / 6;
      final branchX = (size / 3) * math.cos(angle);
      final branchY = (size / 3) * math.sin(angle);
      
      canvas.drawLine(
        Offset(branchX, branchY),
        Offset(branchX + (size / 6) * math.cos(branchAngle1), branchY + (size / 6) * math.sin(branchAngle1)),
        strokePaint,
      );
      canvas.drawLine(
        Offset(branchX, branchY),
        Offset(branchX + (size / 6) * math.cos(branchAngle2), branchY + (size / 6) * math.sin(branchAngle2)),
        strokePaint,
      );
    }
  }
  
  void _drawButterfly(Canvas canvas, double size, Paint paint, Paint strokePaint) {
    // Left wing
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-size / 4, 0), width: size / 2, height: size / 3),
      paint,
    );
    // Right wing
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size / 4, 0), width: size / 2, height: size / 3),
      paint,
    );
    // Body
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: size / 6, height: size / 2),
      strokePaint,
    );
  }
  
  void _drawFish(Canvas canvas, double size, Paint paint, Paint strokePaint) {
    final path = Path();
    path.moveTo(size / 2, 0);
    path.cubicTo(size / 4, -size / 3, -size / 2, -size / 4, -size / 2, 0);
    path.cubicTo(-size / 2, size / 4, size / 4, size / 3, size / 2, 0);
    // Tail
    path.lineTo(size, -size / 4);
    path.lineTo(size, size / 4);
    path.close();
    canvas.drawPath(path, paint);
    canvas.drawPath(path, strokePaint);
  }
  
  void _drawBird(Canvas canvas, double size, Paint paint, Paint strokePaint) {
    final path = Path();
    path.moveTo(-size / 2, 0);
    path.cubicTo(-size / 4, -size / 3, size / 4, -size / 3, size / 2, 0);
    path.cubicTo(size / 4, size / 4, -size / 4, size / 4, -size / 2, 0);
    // Wing
    path.moveTo(0, -size / 6);
    path.cubicTo(size / 3, -size / 3, size / 3, size / 6, 0, 0);
    canvas.drawPath(path, paint);
    canvas.drawPath(path, strokePaint);
  }
  
  void _drawGlassShine(Canvas canvas, double size) {
    final shinePaint = Paint()
      ..color = Colors.white.withOpacity(0.4)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-size / 6, -size / 6),
        width: size / 4,
        height: size / 6,
      ),
      shinePaint,
    );
  }
  
  void _drawCenterDecoration(Canvas canvas, Offset center) {
    final paint = Paint()
      ..color = Colors.amber.withOpacity(0.6)
      ..style = PaintingStyle.fill;
    
    canvas.drawCircle(center, 15, paint);
    
    final strokePaint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    
    canvas.drawCircle(center, 15, strokePaint);
  }
  
  @override
  bool shouldRepaint(covariant KaleidoscopePainter oldDelegate) {
    return oldDelegate.elements != elements ||
           oldDelegate.segments != segments ||
           oldDelegate.radius != radius;
  }
}