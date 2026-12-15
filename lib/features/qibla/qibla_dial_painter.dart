import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Custom serene geometric Qibla compass dial painted in LTR/true-bearing space.
class QiblaDialPainter extends CustomPainter {
  const QiblaDialPainter({
    required this.headingDegrees,
    required this.qiblaBearingDegrees,
    required this.isAligned,
    required this.ringColor,
    required this.tickColor,
    required this.primaryColor,
    required this.accentGold,
    required this.alignedColor,
    required this.northColor,
  });

  final double headingDegrees;
  final double qiblaBearingDegrees;
  final bool isAligned;
  final Color ringColor;
  final Color tickColor;
  final Color primaryColor;
  final Color accentGold;
  final Color alignedColor;
  final Color northColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 12;

    // Outer subtle ring (glows calmly when aligned within ±2.5°).
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isAligned ? 3.5 : 1.5
      ..color = isAligned ? alignedColor : ringColor;
    canvas.drawCircle(center, radius, outerPaint);

    // Top alignment notch (phone top axis).
    final notchPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = isAligned ? alignedColor : primaryColor;
    final notchPath = Path()
      ..moveTo(center.dx, center.dy - radius - 8)
      ..lineTo(center.dx - 6, center.dy - radius + 2)
      ..lineTo(center.dx + 6, center.dy - radius + 2)
      ..close();
    canvas.drawPath(notchPath, notchPaint);

    // Rotating compass rose anchored to magnetic/true North.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-headingDegrees * math.pi / 180.0);

    // 36 degree ticks (major every 30°, minor every 10°).
    final majorTickPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final minorTickPaint = Paint()
      ..color = tickColor.withValues(alpha: 0.45)
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    for (var deg = 0; deg < 360; deg += 10) {
      final rad = (deg - 90) * math.pi / 180.0;
      final isMajor = deg % 30 == 0;
      final inner = radius - (isMajor ? 14 : 8);
      final p1 = Offset(math.cos(rad) * inner, math.sin(rad) * inner);
      final p2 = Offset(math.cos(rad) * (radius - 2), math.sin(rad) * (radius - 2));
      canvas.drawLine(p1, p2, isMajor ? majorTickPaint : minorTickPaint);
    }

    // North marker ('N').
    final northTp = TextPainter(
      text: TextSpan(
        text: 'N',
        style: TextStyle(
          color: northColor,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    northTp.paint(
      canvas,
      Offset(-northTp.width / 2, -(radius - 26) - northTp.height / 2),
    );

    // Qibla needle rotated to [qiblaBearingDegrees] relative to North.
    canvas.rotate(qiblaBearingDegrees * math.pi / 180.0);

    final needleColor = isAligned ? alignedColor : accentGold;
    final needlePaint = Paint()
      ..style = PaintingStyle.fill
      ..color = needleColor;

    final forwardNeedle = Path()
      ..moveTo(0, -(radius - 32))
      ..lineTo(-11, 0)
      ..lineTo(0, -14)
      ..lineTo(11, 0)
      ..close();
    canvas.drawPath(forwardNeedle, needlePaint);

    // Kaaba icon badge near the tip of the Qibla needle.
    final kaabaRect = Rect.fromCenter(
      center: Offset(0, -(radius - 22)),
      width: 14,
      height: 14,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaabaRect, const Radius.circular(3)),
      Paint()..color = isAligned ? alignedColor : primaryColor,
    );
    canvas.drawLine(
      Offset(-6, -(radius - 25)),
      Offset(6, -(radius - 25)),
      Paint()
        ..color = accentGold
        ..strokeWidth = 1.6,
    );

    // Center hub circle.
    canvas.drawCircle(
      Offset.zero,
      7,
      Paint()..color = isAligned ? alignedColor : primaryColor,
    );
    canvas.drawCircle(
      Offset.zero,
      3,
      Paint()..color = Colors.white,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant QiblaDialPainter oldDelegate) {
    return oldDelegate.headingDegrees != headingDegrees ||
        oldDelegate.qiblaBearingDegrees != qiblaBearingDegrees ||
        oldDelegate.isAligned != isAligned ||
        oldDelegate.primaryColor != primaryColor;
  }
}
