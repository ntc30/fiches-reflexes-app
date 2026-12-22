import 'package:flutter/material.dart';
import '../pwa_install.dart';
import '../theme.dart';
import 'emergency_sheet.dart';
import 'install_sheet.dart';
import 'theme_sheet.dart';

class ClicBottomNavBar extends StatelessWidget {
  final ClicPalette palette;
  final int activeIndex; // 0 = Accueil, 1 = Quiz
  final VoidCallback onHome;
  final VoidCallback onQuiz;

  const ClicBottomNavBar({
    super.key,
    required this.palette,
    required this.activeIndex,
    required this.onHome,
    required this.onQuiz,
  });

  Widget _item({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    final p = palette;
    final fg = active ? p.accent : p.muted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: iconColor ?? fg),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontSize: 11.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;

    return Container(
      decoration: BoxDecoration(
        color: p.navBg,
        border: Border(top: BorderSide(color: p.navBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Row(
            children: [
              _item(
                icon: activeIndex == 0 ? Icons.home : Icons.home_outlined,
                label: 'Accueil',
                active: activeIndex == 0,
                onTap: onHome,
              ),
              _item(
                icon: activeIndex == 1 ? Icons.quiz : Icons.quiz_outlined,
                label: 'Quiz',
                active: activeIndex == 1,
                onTap: onQuiz,
              ),
              _item(
                icon: Icons.emergency,
                label: 'Urgences',
                active: false,
                iconColor: const Color(0xFFFF5252),
                onTap: () => showEmergencySheet(context, palette: p),
              ),
              _item(
                icon: Icons.palette_outlined,
                label: 'Thème',
                active: false,
                onTap: () => showThemeSheet(context),
              ),
              if (isPwaInstallAvailable())
                _item(
                  icon: Icons.install_mobile,
                  label: 'Installer',
                  active: false,
                  iconColor: p.accent,
                  onTap: () => showInstallSheet(context, palette: p),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
