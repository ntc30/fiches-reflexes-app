import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../fiche_service.dart';
import '../theme.dart';
import 'app_background.dart';

class TopicVisual {
  final IconData icon;
  final List<Color> darkColors;
  final List<Color> lightColors;
  final Color lightIconColor;
  final String subtitle;

  const TopicVisual({
    required this.icon,
    required this.darkColors,
    required this.lightColors,
    required this.lightIconColor,
    required this.subtitle,
  });
}

TopicVisual visualForFicheKey(String rawKey) {
  final key = foldText(rawKey);
  if (key.contains('addict')) {
    return const TopicVisual(
      icon: Icons.health_and_safety,
      darkColors: [Color(0xFF134E4A), Color(0xFF162638)],
      lightColors: [Color(0xFFCCFBF1), Color(0xFFF0FDFA)],
      lightIconColor: Color(0xFF0F766E),
      subtitle: 'Santé & liberté',
    );
  }
  if (key.contains('discrimin')) {
    return const TopicVisual(
      icon: Icons.diversity_3,
      darkColors: [Color(0xFF1E3A5F), Color(0xFF162638)],
      lightColors: [Color(0xFFDBEAFE), Color(0xFFEFF6FF)],
      lightIconColor: Color(0xFF1D4ED8),
      subtitle: 'Respect & égalité',
    );
  }
  if (key.contains('harcel')) {
    return const TopicVisual(
      icon: Icons.shield,
      darkColors: [Color(0xFF1E293B), Color(0xFF0F3443)],
      lightColors: [Color(0xFFE0E7FF), Color(0xFFEEF2FF)],
      lightIconColor: Color(0xFF4338CA),
      subtitle: 'Stop au silence',
    );
  }
  if (key.contains('violen')) {
    return const TopicVisual(
      icon: Icons.front_hand,
      darkColors: [Color(0xFF4C1D24), Color(0xFF162638)],
      lightColors: [Color(0xFFFEE2E2), Color(0xFFFEF2F2)],
      lightIconColor: Color(0xFFB91C1C),
      subtitle: 'Reconnaître & agir',
    );
  }
  if (key.contains('prostitut') || key.contains('exploit')) {
    return const TopicVisual(
      icon: Icons.gpp_maybe,
      darkColors: [Color(0xFF3B1D5E), Color(0xFF162638)],
      lightColors: [Color(0xFFF3E8FF), Color(0xFFFAF5FF)],
      lightIconColor: Color(0xFF7E22CE),
      subtitle: 'Se protéger',
    );
  }
  return const TopicVisual(
    icon: Icons.description,
    darkColors: [Color(0xFF1B3552), Color(0xFF162638)],
    lightColors: [Color(0xFFE2E8F0), Color(0xFFF8FAFC)],
    lightIconColor: Color(0xFF0B3B8C),
    subtitle: 'Fiche réflexe',
  );
}

class FicheCard extends StatefulWidget {
  final Fiche fiche;
  final VoidCallback onTap;
  final bool hasVideo;
  final ClicPalette palette;
  final List<String> snippets;
  final int staggerIndex;

  const FicheCard(
    this.fiche, {
    super.key,
    required this.onTap,
    required this.palette,
    this.hasVideo = false,
    this.snippets = const [],
    this.staggerIndex = 0,
  });

  @override
  State<FicheCard> createState() => _FicheCardState();
}

class _FicheCardState extends State<FicheCard> {
  Timer? _timer;
  int _slide = 0;

  int get _slideCount => 1 + widget.snippets.length;

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  @override
  void didUpdateWidget(covariant FicheCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.snippets.length != widget.snippets.length ||
        oldWidget.palette.highContrast != widget.palette.highContrast) {
      _slide = 0;
      _restartTimer();
    }
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = null;
    if (widget.palette.highContrast || widget.snippets.isEmpty) return;
    // Slight stagger so neighboring cards transition gracefully instead of all at once.
    final delayMs = 2600 + (widget.staggerIndex % 5) * 650;
    _timer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      _advance();
      _timer = Timer.periodic(const Duration(milliseconds: 3800), (_) {
        if (mounted) _advance();
      });
    });
  }

  void _advance() {
    if (_slideCount <= 1) return;
    setState(() => _slide = (_slide + 1) % _slideCount);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _gradientBox(TopicVisual visual, Widget child) {
    final p = widget.palette;
    final colors = p.isDark ? visual.darkColors : visual.lightColors;
    return Container(
      decoration: BoxDecoration(
        color: p.highContrast ? const Color(0xFF121212) : null,
        gradient: p.highContrast
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
      ),
      child: child,
    );
  }

  Widget _slideContent(TopicVisual visual) {
    final p = widget.palette;
    final iconColor = p.highContrast
        ? Colors.amberAccent
        : (p.isDark ? Colors.white.withValues(alpha: 0.92) : visual.lightIconColor);
    final textColor = p.highContrast
        ? Colors.white
        : (p.isDark ? Colors.white.withValues(alpha: 0.95) : const Color(0xFF0F172A));

    if (_slide == 0 || widget.snippets.isEmpty) {
      final posterUrl = widget.fiche.posterUrl;
      if (posterUrl != null) {
        return CachedNetworkImage(
          key: const ValueKey('poster'),
          imageUrl: posterUrl,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          placeholder: (_, __) => _gradientBox(
            visual,
            Center(child: Icon(visual.icon, size: 46, color: iconColor)),
          ),
          errorWidget: (_, __, ___) => _gradientBox(
            visual,
            Center(child: Icon(visual.icon, size: 46, color: iconColor)),
          ),
        );
      }
      return _gradientBox(
        visual,
        Stack(key: const ValueKey('art'), fit: StackFit.expand, children: [
          if (!p.highContrast)
            Positioned(
              right: -18,
              bottom: -18,
              child: Icon(
                visual.icon,
                size: 100,
                color: iconColor.withValues(alpha: p.isDark ? 0.12 : 0.10),
              ),
            ),
          Center(
            child: Icon(visual.icon, size: 46, color: iconColor),
          ),
        ]),
      );
    }

    final snippet = widget.snippets[(_slide - 1) % widget.snippets.length];
    return _gradientBox(
      visual,
      Padding(
        key: ValueKey('snip_$_slide'),
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 26),
        child: Center(
          child: Text(
            snippet,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textColor,
              fontSize: 12.2,
              fontWeight: FontWeight.w700,
              height: 1.28,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final visual = visualForFicheKey('${widget.fiche.stem} ${widget.fiche.title}');

    return FlashTile(
      radius: 20,
      palette: p,
      onTap: widget.onTap,
      builder: (fg, accent) => Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(
              visual.icon,
              size: 18,
              color: p.isDark ? accent : visual.lightIconColor,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                widget.fiche.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 2),
          Text(
            visual.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.muted, fontSize: 11.5),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border.withValues(alpha: 0.7)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Stack(fit: StackFit.expand, children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 520),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: _slideContent(visual),
                  ),
                  if (_slideCount > 1 && !p.highContrast)
                    Positioned(
                      left: 8,
                      bottom: 9,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(_slideCount, (i) {
                          final active = i == _slide;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.only(right: 4),
                            width: active ? 12 : 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: (p.isDark ? Colors.white : visual.lightIconColor)
                                  .withValues(alpha: active ? 0.9 : 0.35),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          );
                        }),
                      ),
                    ),
                  if (widget.hasVideo)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow, color: Colors.white, size: 13),
                            SizedBox(width: 2),
                            Text(
                              'Vidéo',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
