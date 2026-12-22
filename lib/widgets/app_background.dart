import 'package:flutter/material.dart';
import '../theme.dart';
import 'snow_overlay.dart';

const navy = Color(0xFF0B1F4B);
const sky = Color(0xFF4DA3FF);
const appTitle = 'Clic30';
const logoBackground = 'assets/images/logo_MPF.png';

class AppBackground extends StatelessWidget {
  final Widget child;
  final IconData? watermark;
  final ClicPalette palette;
  const AppBackground({
    super.key,
    required this.child,
    required this.palette,
    this.watermark,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      decoration: BoxDecoration(
        color: p.highContrast ? Colors.black : null,
        gradient: p.highContrast
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [p.bgTop, p.bgBottom],
              ),
      ),
      child: Stack(children: [
        if (!p.highContrast)
          Positioned.fill(
            child: LayoutBuilder(builder: (context, box) {
              final side =
                  (box.biggest.shortestSide * 0.50).clamp(160.0, 320.0).toDouble();
              return Center(
                child: Opacity(
                  opacity: p.isDark ? 0.06 : 0.04,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(side * 0.2),
                    child: Image.asset(
                      logoBackground,
                      width: side,
                      height: side,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              );
            }),
          ),
        if (!p.highContrast && watermark != null)
          Positioned(
            bottom: 24,
            right: -30,
            child: Icon(
              watermark,
              size: 210,
              color: (p.isDark ? Colors.white : p.accent)
                  .withValues(alpha: p.isDark ? 0.04 : 0.04),
            ),
          ),
        if (p.winter && !p.highContrast)
          Positioned.fill(
            child: SnowOverlay(isDark: p.isDark),
          ),
        SafeArea(child: child),
      ]),
    );
  }
}

class FlashTile extends StatefulWidget {
  final Widget Function(Color fg, Color accent) builder;
  final VoidCallback onTap;
  final double radius;
  final ClicPalette palette;
  final Color? backgroundColor;
  final Color? borderColor;

  const FlashTile({
    super.key,
    required this.builder,
    required this.onTap,
    required this.palette,
    this.radius = 20,
    this.backgroundColor,
    this.borderColor,
  });

  @override
  State<FlashTile> createState() => _FlashTileState();
}

class _FlashTileState extends State<FlashTile> {
  bool pressed = false;

  Future<void> _tap() async {
    setState(() => pressed = true);
    await Future.delayed(const Duration(milliseconds: 70));
    if (!mounted) return;
    widget.onTap();
    await Future.delayed(const Duration(milliseconds: 110));
    if (mounted) setState(() => pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final bg = widget.backgroundColor ?? p.surface;
    final border = widget.borderColor ?? p.border;
    return AnimatedScale(
      scale: pressed ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 70),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(widget.radius),
          border: Border.all(
            color: pressed ? p.accent : border,
            width: p.highContrast ? 2 : 1,
          ),
          boxShadow: p.highContrast
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: p.isDark ? 0.22 : 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(widget.radius),
            splashColor: p.accent.withValues(alpha: 0.14),
            onTap: pressed ? null : _tap,
            child: widget.builder(p.text, p.accent),
          ),
        ),
      ),
    );
  }
}
