import 'package:flutter/material.dart';

const navy = Color(0xFF0B1F4B);
const sky = Color(0xFF4DA3FF);
const appTitle = 'Clic30';
const logoBackground = 'assets/images/logo_MPF.png';

class AppBackground extends StatelessWidget {
  final Widget child;
  final IconData? watermark;
  final bool highContrast;
  const AppBackground({
    super.key,
    required this.child,
    this.watermark,
    this.highContrast = false,
  });

  Widget _circle(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );

  @override
  Widget build(BuildContext context) {
    if (highContrast) {
      return Container(
        color: Colors.black,
        child: SafeArea(child: child),
      );
    }
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF071336), navy, Color(0xFF1B4F9C)],
        ),
      ),
      child: Stack(children: [
        Positioned.fill(
          child: LayoutBuilder(builder: (context, box) {
            final side =
                (box.biggest.shortestSide * 0.55).clamp(180.0, 340.0).toDouble();
            return Center(
              child: Opacity(
                opacity: 0.10,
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
        Positioned(
          top: -80,
          right: -60,
          child: _circle(240, sky.withValues(alpha: 0.12)),
        ),
        Positioned(
          bottom: -100,
          left: -80,
          child: _circle(300, Colors.white.withValues(alpha: 0.06)),
        ),
        Positioned(
          top: 260,
          left: -50,
          child: _circle(120, sky.withValues(alpha: 0.08)),
        ),
        if (watermark != null)
          Positioned(
            bottom: 30,
            right: -30,
            child: Icon(
              watermark,
              size: 240,
              color: Colors.white.withValues(alpha: 0.05),
            ),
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
  final bool highContrast;
  const FlashTile({
    super.key,
    required this.builder,
    required this.onTap,
    this.radius = 24,
    this.highContrast = false,
  });
  @override
  State<FlashTile> createState() => _FlashTileState();
}

class _FlashTileState extends State<FlashTile> {
  bool flash = false;

  Future<void> _tap() async {
    setState(() => flash = true);
    await Future.delayed(const Duration(milliseconds: 90));
    if (!mounted) return;
    widget.onTap();
    await Future.delayed(const Duration(milliseconds: 120));
    if (mounted) setState(() => flash = false);
  }

  @override
  Widget build(BuildContext context) {
    final hc = widget.highContrast;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      decoration: BoxDecoration(
        color: flash ? Colors.white : (hc ? Colors.black : null),
        gradient: (flash || hc)
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.20),
                  Colors.white.withValues(alpha: 0.06),
                ],
              ),
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(
          color: flash ? Colors.white : (hc ? Colors.white : sky),
          width: hc ? 2 : 1.5,
        ),
        boxShadow: hc
            ? null
            : [
                BoxShadow(
                  color: flash
                      ? Colors.white.withValues(alpha: 0.6)
                      : sky.withValues(alpha: 0.25),
                  blurRadius: flash ? 20 : 14,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(widget.radius),
          splashColor: Colors.white24,
          onTap: flash ? null : _tap,
          child: widget.builder(
            flash ? navy : Colors.white,
            flash ? navy : (hc ? Colors.amberAccent : sky),
          ),
        ),
      ),
    );
  }
}
