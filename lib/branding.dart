import 'package:flutter/material.dart';

class StrokedText extends StatelessWidget {
  final String text;
  final double size;
  final Color fill;
  final Color stroke;
  final Color glow;
  final double strokeWidth;
  const StrokedText(
    this.text, {
    super.key,
    required this.size,
    required this.fill,
    required this.stroke,
    required this.glow,
    this.strokeWidth = 6,
  });

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(fontSize: size, fontWeight: FontWeight.w900, height: 1.0, letterSpacing: 1);
    return Stack(children: [
      Text(
        text,
        style: base.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeJoin = StrokeJoin.round
            ..color = stroke,
          shadows: [Shadow(color: glow, blurRadius: 18), Shadow(color: glow, blurRadius: 6)],
        ),
      ),
      Text(text, style: base.copyWith(color: fill)),
    ]);
  }
}

class ClicTitle extends StatelessWidget {
  const ClicTitle({super.key});

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisSize: MainAxisSize.min, children: const [
            StrokedText('CLIC', size: 44, fill: Colors.white, stroke: Color(0xFF29B6F6), glow: Color(0xFF29B6F6)),
            SizedBox(width: 10),
            StrokedText('30', size: 44, fill: Color(0xFFE53935), stroke: Color(0xFFFFC107), glow: Color(0xFFFFC107)),
          ]),
          const SizedBox(height: 4),
          const Text(
            'PRÉVENTION JEUNESSE • GENDARMERIE NATIONALE • MPF30',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
            ),
          ),
        ]),
      );
}
