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

class FicheCard extends StatelessWidget {
  final Fiche fiche;
  final VoidCallback onTap;
  final bool hasVideo;
  final ClicPalette palette;

  const FicheCard(
    this.fiche, {
    super.key,
    required this.onTap,
    required this.palette,
    this.hasVideo = false,
  });

  Widget _topicArtwork(TopicVisual visual) {
    final p = palette;
    final colors = p.isDark ? visual.darkColors : visual.lightColors;
    final iconColor = p.highContrast
        ? Colors.amberAccent
        : (p.isDark ? Colors.white.withValues(alpha: 0.9) : visual.lightIconColor);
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
      child: Stack(fit: StackFit.expand, children: [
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

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final visual = visualForFicheKey('${fiche.stem} ${fiche.title}');
    final posterUrl = fiche.posterUrl;
    return FlashTile(
      radius: 20,
      palette: p,
      onTap: onTap,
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
                fiche.title,
                maxLines: 2,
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
                  if (posterUrl != null)
                    CachedNetworkImage(
                      imageUrl: posterUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => _topicArtwork(visual),
                      errorWidget: (_, __, ___) => _topicArtwork(visual),
                    )
                  else
                    _topicArtwork(visual),
                  if (hasVideo)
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
