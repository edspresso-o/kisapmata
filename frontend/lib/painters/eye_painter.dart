// File: lib/painters/eye_painter.dart
import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:ui' as ui;

class EyePainter extends CustomPainter {
  final String stateKey;
  final double zoom;
  final bool gradCamOn;

  EyePainter({required this.stateKey, required this.zoom, required this.gradCamOn});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(zoom, zoom);

    final h = size.height;
    final w = size.width;

    // 1. Sclera
    final scleraRect = Rect.fromCenter(center: Offset.zero, width: w * 0.76, height: h * 0.68);
    canvas.drawOval(scleraRect, Paint()..color = const Color(0xFFFAFAFA));

    // 2. Vascular Injection
    if (stateKey == 'keratitis') {
      final vesselPaint = Paint()
        ..color = const Color(0xB3EF4444)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;

      for (int i = 0; i < 7; i++) {
        Path p1 = Path()..moveTo(-w * 0.3, -h * 0.12 + (i * 8))..quadraticBezierTo(-w * 0.12, -h * 0.05, -w * 0.08, 0);
        canvas.drawPath(p1, vesselPaint);

        Path p2 = Path()..moveTo(w * 0.3, h * 0.12 - (i * 8))..quadraticBezierTo(w * 0.12, h * 0.05, w * 0.08, 0);
        canvas.drawPath(p2, vesselPaint);
      }
    }

    // 3. Iris
    final irisRadius = h * 0.3;
    final irisPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset.zero, irisRadius,
        const [Color(0xFF361E12), Color(0xFF1C0D05), Color(0xFF0C0400)],
        const [0.0, 0.75, 1.0],
      );
    canvas.drawCircle(Offset.zero, irisRadius, irisPaint);

    final strokePaint = Paint()
      ..color = const Color(0x1FFCA311)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (int angle = 0; angle < 360; angle += 15) {
      double rad = angle * pi / 180;
      canvas.drawLine(Offset.zero, Offset(cos(rad) * irisRadius, sin(rad) * irisRadius), strokePaint);
    }

    // 4. Lens
    final lensRadius = h * 0.12;
    Paint lensPaint = Paint();
    if (stateKey == 'cataract') {
      lensPaint.shader = ui.Gradient.radial(
        Offset.zero, lensRadius,
        const [Color(0xFFFFFFFF), Color(0xFFE2E8F0), Color(0xFF1E293B)],
        const [0.0, 0.65, 1.0],
      );
    } else {
      lensPaint.color = Colors.black;
    }
    canvas.drawCircle(Offset.zero, lensRadius, lensPaint);

    // 5. Corneal Ulcer
    if (stateKey == 'keratitis') {
      canvas.save();
      canvas.translate(-25, -12);
      final ulcerRadius = h * 0.085;
      final ulcerPaint = Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero, ulcerRadius,
          const [Color(0xFFFFFFFF), Color(0xFFFEF08A), Color(0x00EF4444)],
          const [0.0, 0.5, 1.0],
        );
      canvas.drawCircle(Offset.zero, ulcerRadius, ulcerPaint);

      final outlineRect = Rect.fromCenter(center: Offset.zero, width: h * 0.12, height: h * 0.08);
      final outlinePaint = Paint()
        ..color = const Color(0x99FEF08A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      canvas.rotate(pi / 4);
      canvas.drawOval(outlineRect, outlinePaint);
      canvas.restore();
    }

    // 6. Surface moisture
    final reflectionPaint = Paint()..color = const Color(0x73FFFFFF);
    canvas.drawCircle(Offset(h * 0.11, -h * 0.11), h * 0.03, reflectionPaint);

    canvas.restore(); 

    // 7. Grad-CAM Overlay 
    if (gradCamOn && stateKey != 'normal') {
      canvas.save();
      double focusX = w / 2;
      double focusY = h / 2;

      if (stateKey == 'keratitis') {
        focusX -= (25 * zoom);
        focusY -= (12 * zoom);
      }

      final camRadius = h * 0.45 * zoom;
      final camPaint = Paint()
        ..shader = ui.Gradient.radial(
          Offset(focusX, focusY), camRadius,
          const [Color(0xB3FCA311), Color(0x59EF4444), Color(0x0014213D)],
          const [0.0, 0.5, 1.0],
        );
      canvas.drawCircle(Offset(focusX, focusY), camRadius, camPaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant EyePainter oldDelegate) {
    return stateKey != oldDelegate.stateKey || zoom != oldDelegate.zoom || gradCamOn != oldDelegate.gradCamOn;
  }
}