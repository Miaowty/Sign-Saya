import 'dart:math' as math;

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

/// Draws live 21-point hand skeleton overlays aligned to a `BoxFit.cover`
/// camera preview using the source frame's intrinsic [sourceWidth] and
/// [sourceHeight].
class HandLandmarkPainter extends CustomPainter {
  const HandLandmarkPainter({
    required this.hands,
    this.sourceWidth = 0,
    this.sourceHeight = 0,
    this.mirrorX = true,
    this.lineColor = const Color(0xFF14B8A6),
    this.pointColor = const Color(0xFFF59E0B),
  });

  final List<List<Landmark2D>> hands;
  final int sourceWidth;
  final int sourceHeight;
  final bool mirrorX;
  final Color lineColor;
  final Color pointColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (hands.isEmpty) return;

    // Match CSS `object-fit: cover` / Flutter `BoxFit.cover` geometry so
    // normalized MediaPipe coordinates align pixel-accurately with the video.
    final double renderedW;
    final double renderedH;
    final double offsetX;
    final double offsetY;
    if (sourceWidth > 0 && sourceHeight > 0) {
      final scale = math.max(
        size.width / sourceWidth,
        size.height / sourceHeight,
      );
      renderedW = sourceWidth * scale;
      renderedH = sourceHeight * scale;
      offsetX = (size.width - renderedW) / 2.0;
      offsetY = (size.height - renderedH) / 2.0;
    } else {
      renderedW = size.width;
      renderedH = size.height;
      offsetX = 0;
      offsetY = 0;
    }

    final linePaint = Paint()
      ..color = lineColor.withValues(alpha: 0.92)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final ringPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final pointPaint = Paint()
      ..color = pointColor
      ..style = PaintingStyle.fill;

    Offset toOffset(Landmark2D lm) {
      final normX = mirrorX ? (1.0 - lm.x) : lm.x;
      return Offset(
        offsetX + normX * renderedW,
        offsetY + lm.y * renderedH,
      );
    }

    for (final landmarks in hands) {
      if (landmarks.length != 21) continue;
      for (final (a, b) in kHandSkeletonConnections) {
        canvas.drawLine(
          toOffset(landmarks[a]),
          toOffset(landmarks[b]),
          linePaint,
        );
      }
      for (var i = 0; i < landmarks.length; i++) {
        final pt = toOffset(landmarks[i]);
        final isTip = i == 4 || i == 8 || i == 12 || i == 16 || i == 20;
        final radius = isTip ? 6.0 : 4.5;
        canvas.drawCircle(pt, radius + 1.5, ringPaint);
        canvas.drawCircle(pt, radius, pointPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant HandLandmarkPainter oldDelegate) {
    return oldDelegate.hands != hands ||
        oldDelegate.sourceWidth != sourceWidth ||
        oldDelegate.sourceHeight != sourceHeight ||
        oldDelegate.mirrorX != mirrorX ||
        oldDelegate.lineColor != lineColor;
  }
}
