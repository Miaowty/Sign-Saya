import 'package:flutter/material.dart';

import '../hand_tracker.dart';

/// MediaPipe 21-landmark hand skeleton connections.
const List<(int, int)> kHandSkeletonConnections = [
  (0, 1), (1, 2), (2, 3), (3, 4), // Thumb
  (0, 5), (5, 6), (6, 7), (7, 8), // Index
  (5, 9), (9, 10), (10, 11), (11, 12), // Middle
  (9, 13), (13, 14), (14, 15), (15, 16), // Ring
  (13, 17), (0, 17), (17, 18), (18, 19), (19, 20), // Pinky + palm
];

/// Draws a live 21-point hand skeleton overlay from normalized image landmarks.
class HandLandmarkPainter extends CustomPainter {
  const HandLandmarkPainter({
    required this.landmarks,
    this.mirrorX = true,
    this.lineColor = const Color(0xFF0D9488),
    this.pointColor = const Color(0xFFF59E0B),
  });

  final List<Landmark2D> landmarks;
  final bool mirrorX;
  final Color lineColor;
  final Color pointColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (landmarks.length != 21) return;

    final linePaint = Paint()
      ..color = lineColor.withValues(alpha: 0.9)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final pointPaint = Paint()
      ..color = pointColor
      ..style = PaintingStyle.fill;

    Offset toOffset(Landmark2D lm) {
      final x = (mirrorX ? (1.0 - lm.x) : lm.x).clamp(0.0, 1.0) * size.width;
      final y = lm.y.clamp(0.0, 1.0) * size.height;
      return Offset(x, y);
    }

    for (final (a, b) in kHandSkeletonConnections) {
      canvas.drawLine(toOffset(landmarks[a]), toOffset(landmarks[b]), linePaint);
    }
    for (final lm in landmarks) {
      canvas.drawCircle(toOffset(lm), 4.5, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant HandLandmarkPainter oldDelegate) {
    return oldDelegate.landmarks != landmarks ||
        oldDelegate.mirrorX != mirrorX ||
        oldDelegate.lineColor != lineColor;
  }
}
