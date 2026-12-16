import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Real-time ECG Vector Feed Waveform with custom animation and tracking node.
class PulseSineWaveform extends StatefulWidget {
  final Color primaryColor;
  final double height;

  const PulseSineWaveform({
    super.key,
    this.primaryColor = AppColors.hudPrimary,
    this.height = 48.0,
  });

  @override
  State<PulseSineWaveform> createState() => _PulseSineWaveformState();
}

class _PulseSineWaveformState extends State<PulseSineWaveform>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          size: Size(double.infinity, widget.height),
          painter: _WaveformPainter(
            color: widget.primaryColor,
            pulseProgress: _controller.value,
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final Color color;
  final double pulseProgress;

  _WaveformPainter({required this.color, required this.pulseProgress});

  @override
  void paint(Canvas canvas, Size size) {
    // 300 x 48 coordinate space normalized
    final scaleX = size.width / 300.0;
    final scaleY = size.height / 48.0;

    // Center grid guide line
    final gridPaint = Paint()
      ..color = AppColors.hudSurfaceHigh
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(0, 24 * scaleY),
      Offset(size.width, 24 * scaleY),
      gridPaint,
    );

    // Exact ECG path
    final path = Path()
      ..moveTo(0 * scaleX, 24 * scaleY)
      ..lineTo(35 * scaleX, 24 * scaleY)
      ..lineTo(45 * scaleX, 10 * scaleY)
      ..lineTo(55 * scaleX, 38 * scaleY)
      ..lineTo(65 * scaleX, 6 * scaleY)
      ..lineTo(75 * scaleX, 32 * scaleY)
      ..lineTo(85 * scaleX, 24 * scaleY)
      ..lineTo(140 * scaleX, 24 * scaleY)
      ..lineTo(150 * scaleX, 12 * scaleY)
      ..lineTo(160 * scaleX, 36 * scaleY)
      ..lineTo(170 * scaleX, 8 * scaleY)
      ..lineTo(180 * scaleX, 30 * scaleY)
      ..lineTo(190 * scaleX, 24 * scaleY)
      ..lineTo(245 * scaleX, 24 * scaleY)
      ..lineTo(255 * scaleX, 10 * scaleY)
      ..lineTo(265 * scaleX, 38 * scaleY)
      ..lineTo(275 * scaleX, 6 * scaleY)
      ..lineTo(285 * scaleX, 30 * scaleY)
      ..lineTo(295 * scaleX, 24 * scaleY)
      ..lineTo(300 * scaleX, 24 * scaleY);

    // Glow shadow
    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.35 + (0.15 * pulseProgress))
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
    canvas.drawPath(path, glowPaint);

    // Sharp foreground laser stroke
    final laserPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size.width, 0),
        [
          color.withValues(alpha: 0.3),
          color,
          AppColors.hudTertiary,
        ],
        [0.0, 0.7, 1.0],
      )
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, laserPaint);

    // Dynamic tracking node at peak (275, 6)
    final nodeOffset = Offset(275 * scaleX, 6 * scaleY);
    final haloRadius = 4.0 + (pulseProgress * 3.0);
    canvas.drawCircle(
      nodeOffset,
      haloRadius,
      Paint()
        ..color = color.withValues(alpha: 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
    );
    canvas.drawCircle(
      nodeOffset,
      2.5,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.pulseProgress != pulseProgress || oldDelegate.color != color;
  }
}
