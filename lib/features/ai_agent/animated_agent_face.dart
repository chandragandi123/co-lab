import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/colab_theme.dart';

enum AgentMood { idle, listening, thinking, happy }

/// Expressive animated AI face rendered with CustomPainter.
class AnimatedAgentFace extends StatefulWidget {
  const AnimatedAgentFace({
    super.key,
    this.size = 62,
    this.mood = AgentMood.idle,
    this.isDragging = false,
  });

  final double size;
  final AgentMood mood;
  final bool isDragging;

  @override
  State<AnimatedAgentFace> createState() => _AnimatedAgentFaceState();
}

class _AnimatedAgentFaceState extends State<AnimatedAgentFace>
    with TickerProviderStateMixin {
  late final AnimationController _floatController;
  late final AnimationController _blinkController;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatController.dispose();
    _blinkController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _floatController,
        _blinkController,
        _pulseController,
      ]),
      builder: (context, _) {
        final bobOffset =
            math.sin(_floatController.value * math.pi) * (widget.isDragging ? 0 : 3.0);
        final blinkT = _blinkController.value;
        // Blink smoothly near the end of each cycle.
        double openness = 1.0;
        if (blinkT > 0.91 && blinkT < 0.95) {
          openness = 1.0 - ((blinkT - 0.91) / 0.04);
        } else if (blinkT >= 0.95 && blinkT < 0.99) {
          openness = (blinkT - 0.95) / 0.04;
        }

        final gazeX = math.sin(_floatController.value * math.pi * 2) * 1.6;
        final gazeY = widget.mood == AgentMood.thinking ? -1.4 : 0.2;

        return Transform.translate(
          offset: Offset(0, -bobOffset),
          child: Transform.scale(
            scale: widget.isDragging ? 1.08 : 1.0,
            child: SizedBox(
              width: widget.size,
              height: widget.size + 8,
              child: CustomPaint(
                painter: _AgentFacePainter(
                  eyeOpenness: openness.clamp(0.08, 1.0),
                  gazeOffset: Offset(gazeX, gazeY),
                  pulse: _pulseController.value,
                  mood: widget.mood,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AgentFacePainter extends CustomPainter {
  _AgentFacePainter({
    required this.eyeOpenness,
    required this.gazeOffset,
    required this.pulse,
    required this.mood,
  });

  final double eyeOpenness;
  final Offset gazeOffset;
  final double pulse;
  final AgentMood mood;

  @override
  void paint(Canvas canvas, Size size) {
    final bodyDiameter = size.width;
    final center = Offset(bodyDiameter / 2, (bodyDiameter / 2) + 8);
    final radius = bodyDiameter / 2;

    // Soft outer glow
    final glowPaint = Paint()
      ..color = ColabTheme.indigo.withValues(alpha: 0.22 + (pulse * 0.14))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawCircle(center, radius + 2, glowPaint);

    // Antenna stem + glowing beacon
    final stemPaint = Paint()
      ..color = ColabTheme.indigoDeep
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx, center.dy - radius + 2),
      Offset(center.dx, 5),
      stemPaint,
    );
    final beaconPaint = Paint()
      ..color = Color.lerp(ColabTheme.teal, const Color(0xFF34D399), pulse)!;
    canvas.drawCircle(Offset(center.dx, 4), 4.2 + (pulse * 0.8), beaconPaint);

    // Head shell gradient
    final headRect = Rect.fromCircle(center: center, radius: radius);
    final headPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [ColabTheme.indigo, ColabTheme.teal],
      ).createShader(headRect);
    canvas.drawCircle(center, radius, headPaint);

    // Crisp rim highlight
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = Colors.white.withValues(alpha: 0.72);
    canvas.drawCircle(center, radius - 1, rimPaint);

    // Dark visor screen inside face
    final visorRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + 1),
        width: bodyDiameter * 0.74,
        height: bodyDiameter * 0.54,
      ),
      Radius.circular(bodyDiameter * 0.24),
    );
    final visorPaint = Paint()..color = const Color(0xFF0F172A);
    canvas.drawRRect(visorRect, visorPaint);

    // Eyes
    final eyeY = center.dy - 2.5 + gazeOffset.dy;
    final eyeSpread = bodyDiameter * 0.165;
    final leftEyeCenter = Offset(center.dx - eyeSpread + gazeOffset.dx, eyeY);
    final rightEyeCenter = Offset(center.dx + eyeSpread + gazeOffset.dx, eyeY);

    final eyeColor = mood == AgentMood.thinking
        ? const Color(0xFFFBBF24)
        : const Color(0xFF38BDF8);
    final eyePaint = Paint()..color = eyeColor;

    final eyeHeight = (bodyDiameter * 0.14) * eyeOpenness;
    final eyeWidth = bodyDiameter * 0.11;

    for (final eyeCenter in [leftEyeCenter, rightEyeCenter]) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: eyeCenter, width: eyeWidth, height: eyeHeight),
        Radius.circular(eyeWidth / 2),
      );
      canvas.drawRRect(rect, eyePaint);

      if (eyeOpenness > 0.5) {
        final glintPaint = Paint()..color = Colors.white.withValues(alpha: 0.9);
        canvas.drawCircle(
          Offset(eyeCenter.dx - 1.2, eyeCenter.dy - (eyeHeight * 0.2)),
          1.4,
          glintPaint,
        );
      }
    }

    // Cheek blush
    final cheekPaint = Paint()
      ..color = const Color(0xFFF472B6).withValues(alpha: 0.35);
    canvas.drawCircle(
      Offset(center.dx - bodyDiameter * 0.24, center.dy + 5.5),
      2.6,
      cheekPaint,
    );
    canvas.drawCircle(
      Offset(center.dx + bodyDiameter * 0.24, center.dy + 5.5),
      2.6,
      cheekPaint,
    );

    // Expressive mouth
    final mouthPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final mouthCenterY = center.dy + bodyDiameter * 0.13;
    if (mood == AgentMood.thinking) {
      // Animated speaking/thinking wave
      final mouthH = 2.5 + (pulse * 3.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(center.dx, mouthCenterY),
            width: 8,
            height: mouthH,
          ),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xFF34D399),
      );
    } else {
      final path = Path()
        ..moveTo(center.dx - 6.5, mouthCenterY - 1)
        ..quadraticBezierTo(
          center.dx,
          mouthCenterY + (mood == AgentMood.happy ? 5.5 : 4.0),
          center.dx + 6.5,
          mouthCenterY - 1,
        );
      canvas.drawPath(path, mouthPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AgentFacePainter oldDelegate) {
    return oldDelegate.eyeOpenness != eyeOpenness ||
        oldDelegate.gazeOffset != gazeOffset ||
        oldDelegate.pulse != pulse ||
        oldDelegate.mood != mood;
  }
}
