import 'package:flutter/material.dart';

enum AppThemeStyle { light, dark }

class ClicPalette {
  final AppThemeStyle style;
  final bool winter;
  final bool highContrast;
  final Color bgTop;
  final Color bgBottom;
  final Color appBarBg;
  final Color appBarFg;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color text;
  final Color muted;
  final Color accent;
  final Color onAccent;
  final Color sosBg;
  final Color sosBorder;
  final Color sosText;
  final Color navBg;
  final Color navBorder;

  const ClicPalette({
    required this.style,
    required this.winter,
    required this.highContrast,
    required this.bgTop,
    required this.bgBottom,
    required this.appBarBg,
    required this.appBarFg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.text,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.sosBg,
    required this.sosBorder,
    required this.sosText,
    required this.navBg,
    required this.navBorder,
  });

  bool get isDark => style == AppThemeStyle.dark || highContrast;

  static ClicPalette of({
    required AppThemeStyle style,
    required bool winter,
    required bool highContrast,
  }) {
    if (highContrast) {
      return const ClicPalette(
        style: AppThemeStyle.dark,
        winter: false,
        highContrast: true,
        bgTop: Colors.black,
        bgBottom: Colors.black,
        appBarBg: Colors.black,
        appBarFg: Colors.white,
        surface: Color(0xFF101010),
        surfaceAlt: Color(0xFF1C1C1C),
        border: Colors.white,
        text: Colors.white,
        muted: Color(0xFFE2E8F0),
        accent: Colors.amberAccent,
        onAccent: Colors.black,
        sosBg: Color(0xFF2B0000),
        sosBorder: Color(0xFFFF6E6E),
        sosText: Colors.white,
        navBg: Colors.black,
        navBorder: Colors.white,
      );
    }

    if (style == AppThemeStyle.light) {
      // Piste B — Clair & Accessible (with optional frosty Winter tint)
      return ClicPalette(
        style: AppThemeStyle.light,
        winter: winter,
        highContrast: false,
        bgTop: winter ? const Color(0xFFE6F0FA) : const Color(0xFFF4F7FB),
        bgBottom: winter ? const Color(0xFFF2F7FC) : const Color(0xFFEBF1F8),
        appBarBg: winter ? const Color(0xFFEDF4FC) : const Color(0xFFFFFFFF),
        appBarFg: const Color(0xFF0F172A),
        surface: Colors.white,
        surfaceAlt: winter ? const Color(0xFFF1F7FD) : const Color(0xFFF1F5F9),
        border: winter ? const Color(0xFFBFD7ED) : const Color(0xFFDBE4F0),
        text: const Color(0xFF0F172A),
        muted: const Color(0xFF475569),
        accent: winter ? const Color(0xFF0D4C92) : const Color(0xFF0B3B8C),
        onAccent: Colors.white,
        sosBg: const Color(0xFFFEF2F2),
        sosBorder: const Color(0xFFFECACA),
        sosText: const Color(0xFF991B1B),
        navBg: Colors.white,
        navBorder: winter ? const Color(0xFFBFD7ED) : const Color(0xFFDBE4F0),
      );
    }

    // Piste D — Discret & Apaisant (Dark slate + turquoise, with optional Winter tint)
    return ClicPalette(
      style: AppThemeStyle.dark,
      winter: winter,
      highContrast: false,
      bgTop: winter ? const Color(0xFF0B1929) : const Color(0xFF0E1B2A),
      bgBottom: winter ? const Color(0xFF132D46) : const Color(0xFF102235),
      appBarBg: winter ? const Color(0xFF091522) : const Color(0xFF0B1521),
      appBarFg: const Color(0xFFF1F5F9),
      surface: winter ? const Color(0xFF152A40) : const Color(0xFF162638),
      surfaceAlt: winter ? const Color(0xFF1B3652) : const Color(0xFF1C3047),
      border: winter ? const Color(0x4D93C5FD) : const Color(0x4094A3B8),
      text: const Color(0xFFF1F5F9),
      muted: const Color(0xFF94A3B8),
      accent: winter ? const Color(0xFF7DD3FC) : const Color(0xFF2DD4BF),
      onAccent: const Color(0xFF082F2E),
      sosBg: const Color(0x2EEF4444),
      sosBorder: const Color(0x88F87171),
      sosText: const Color(0xFFFEE2E2),
      navBg: winter ? const Color(0xFF091522) : const Color(0xFF0B1521),
      navBorder: winter ? const Color(0x3393C5FD) : const Color(0x3394A3B8),
    );
  }

  ThemeData toThemeData() => ThemeData(
        useMaterial3: true,
        brightness: isDark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: bgTop,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: isDark ? Brightness.dark : Brightness.light,
          primary: accent,
          secondary: accent,
          surface: surface,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: appBarBg,
          foregroundColor: appBarFg,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
      );
}
