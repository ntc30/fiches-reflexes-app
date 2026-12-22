import 'dart:math' as math;
import 'package:flutter/material.dart';

class _Snowflake {
  double x; // 0..1
  double y; // 0..1
  final double radius;
  final double speed;
  final double driftAmp;
  final double driftPhase;
  final double opacity;

  _Snowflake({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.driftAmp,
    required this.driftPhase,
    required this.opacity,
  });
}

/// Lightweight, non-interactive snowfall overlay for the seasonal Winter theme.
class SnowOverlay extends StatefulWidget {
  final bool isDark;
  final int flakeCount;
  const SnowOverlay({
    super.key,
    required this.isDark,
    this.flakeCount = 38,
  });

  @override
  State<SnowOverlay> createState() => _SnowOverlayState();
}

class _SnowOverlayState extends State<SnowOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Snowflake> _flakes;
  double _lastTime = 0;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(30);
    _flakes = List.generate(widget.flakeCount, (_) {
      return _Snowflake(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 1.4 + rng.nextDouble() * 2.8,
        speed: 0.035 + rng.nextDouble() * 0.055,
        driftAmp: 0.008 + rng.nextDouble() * 0.016,
        driftPhase: rng.nextDouble() * math.pi * 2,
        opacity: 0.25 + rng.nextDouble() * 0.45,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..addListener(_step);
    _controller.repeat();
  }

  void _step() {
    final t = _controller.value * 20.0;
    var dt = t - _lastTime;
    if (dt < 0) dt += 20.0;
    _lastTime = t;
    for (final f in _flakes) {
      f.y += f.speed * dt;
      if (f.y > 1.05) {
        f.y = -0.05;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (_, __) => CustomPaint(
              painter: _SnowPainter(
                flakes: _flakes,
                time: _controller.value * 20.0,
                baseColor: widget.isDark
                    ? Colors.white
                    : const Color(0xFF93C5FD),
              ),
              size: Size.infinite,
            ),
          ),
        ),
      );
}

class _SnowPainter extends CustomPainter {
  final List<_Snowflake> flakes;
  final double time;
  final Color baseColor;

  _SnowPainter({
    required this.flakes,
    required this.time,
    required this.baseColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final f in flakes) {
      final sway = math.sin(time * 0.9 + f.driftPhase) * f.driftAmp;
      final dx = ((f.x + sway) % 1.0) * size.width;
      final dy = f.y * size.height;
      paint.color = baseColor.withValues(alpha: f.opacity);
      canvas.drawCircle(Offset(dx, dy), f.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter oldDelegate) => true;
}
