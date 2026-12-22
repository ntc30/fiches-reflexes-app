import 'package:flutter/material.dart';
import '../theme.dart';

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
    final base = TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w900,
      height: 1.0,
      letterSpacing: 1,
    );
    return Stack(children: [
      Text(
        text,
        style: base.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeJoin = StrokeJoin.round
            ..color = stroke,
          shadows: [
            Shadow(color: glow, blurRadius: 14),
            Shadow(color: glow, blurRadius: 5),
          ],
        ),
      ),
      Text(text, style: base.copyWith(color: fill)),
    ]);
  }
}

class ClicTitle extends StatelessWidget {
  final ClicPalette? palette;
  const ClicTitle({super.key, this.palette});

  @override
  Widget build(BuildContext context) {
    final isLight = palette != null && !palette!.isDark;
    final winter = palette?.winter ?? false;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          if (isLight) ...[
            Text(
              'CLIC',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
                color: palette!.accent,
                height: 1.0,
              ),
            ),
            const SizedBox(width: 6),
            const Text(
              '30',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
                color: Color(0xFFDC2626),
                height: 1.0,
              ),
            ),
          ] else ...[
            const StrokedText(
              'CLIC',
              size: 38,
              fill: Colors.white,
              stroke: Color(0xFF29B6F6),
              glow: Color(0xFF29B6F6),
            ),
            const SizedBox(width: 8),
            const StrokedText(
              '30',
              size: 38,
              fill: Color(0xFFE53935),
              stroke: Color(0xFFFFC107),
              glow: Color(0xFFFFC107),
            ),
          ],
          if (winter) ...[
            const SizedBox(width: 8),
            Icon(
              Icons.ac_unit,
              size: 20,
              color: isLight ? const Color(0xFF3B82F6) : const Color(0xFFBAE6FD),
            ),
          ],
        ]),
        const SizedBox(height: 3),
        Text(
          'PRÉVENTION JEUNESSE • GENDARMERIE • MPF30',
          style: TextStyle(
            color: isLight ? palette!.muted : Colors.white.withValues(alpha: 0.9),
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
      ]),
    );
  }
}
