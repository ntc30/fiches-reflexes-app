import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../fiche_service.dart';
import 'app_background.dart';

class _TopicVisual {
  final IconData icon;
  final List<Color> colors;
  const _TopicVisual(this.icon, this.colors);
}

_TopicVisual _visualForFiche(Fiche fiche) {
  final key = foldText('${fiche.stem} ${fiche.title}');
  if (key.contains('addict')) {
    return const _TopicVisual(Icons.health_and_safety, [Color(0xFF0E6BA8), Color(0xFF0A2472)]);
  }
  if (key.contains('discrimin')) {
    return const _TopicVisual(Icons.diversity_3, [Color(0xFF00796B), Color(0xFF0B3B4B)]);
  }
  if (key.contains('harcel')) {
    return const _TopicVisual(Icons.shield, [Color(0xFF1565C0), Color(0xFF0B1F4B)]);
  }
  if (key.contains('violen')) {
    return const _TopicVisual(Icons.front_hand, [Color(0xFFC62828), Color(0xFF3E1220)]);
  }
  if (key.contains('prostitut') || key.contains('exploit')) {
    return const _TopicVisual(Icons.gpp_maybe, [Color(0xFF6A1B9A), Color(0xFF1D1B4B)]);
  }
  return const _TopicVisual(Icons.description, [Color(0xFF1B4F9C), navy]);
}

class FicheCard extends StatelessWidget {
  final Fiche fiche;
  final VoidCallback onTap;
  final bool hasVideo;
  final bool highContrast;

  const FicheCard(
    this.fiche, {
    super.key,
    required this.onTap,
    this.hasVideo = false,
    this.highContrast = false,
  });

  Widget _topicArtwork(_TopicVisual visual) => Container(
        decoration: BoxDecoration(
          color: highContrast ? const Color(0xFF121212) : null,
          gradient: highContrast
              ? null
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: visual.colors,
                ),
        ),
        child: Stack(fit: StackFit.expand, children: [
          if (!highContrast)
            Positioned(
              right: -18,
              bottom: -18,
              child: Icon(
                visual.icon,
                size: 110,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
          Center(
            child: Icon(
              visual.icon,
              size: 52,
              color: highContrast ? Colors.amberAccent : Colors.white.withValues(alpha: 0.92),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final visual = _visualForFiche(fiche);
    final posterUrl = fiche.posterUrl;
    return FlashTile(
      radius: 22,
      highContrast: highContrast,
      onTap: onTap,
      builder: (fg, accent) => Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(visual.icon, size: 18, color: accent),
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
          const SizedBox(height: 6),
          Container(
            width: 32,
            height: 3,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: highContrast ? Colors.white70 : Colors.white24,
                ),
                boxShadow: highContrast
                    ? null
                    : const [
                        BoxShadow(
                          color: Colors.black38,
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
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
                      right: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white38),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow, color: Colors.white, size: 14),
                            SizedBox(width: 2),
                            Text(
                              'Vidéo',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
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
