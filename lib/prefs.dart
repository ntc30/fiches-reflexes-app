import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme.dart';

bool _isWinterSeason(DateTime now) =>
    now.month == 12 || now.month == 1 || now.month == 2;

class Prefs {
  static final favorites = ValueNotifier<Set<String>>({});
  static final textScale = ValueNotifier<double>(1.0);
  static final contrast = ValueNotifier<bool>(false);
  static final themeStyle = ValueNotifier<AppThemeStyle>(AppThemeStyle.dark);
  static final winterMode = ValueNotifier<bool>(_isWinterSeason(DateTime.now()));
  static final revision = ValueNotifier<int>(0);

  static void _bump() => revision.value++;

  static ClicPalette get palette => ClicPalette.of(
        style: themeStyle.value,
        winter: winterMode.value,
        highContrast: contrast.value,
      );

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    favorites.value = (p.getStringList('favs') ?? []).toSet();
    textScale.value = (p.getDouble('scale') ?? 1.0).clamp(0.8, 1.8);
    contrast.value = p.getBool('contrast') ?? false;

    final savedStyle = p.getString('theme_style');
    if (savedStyle == 'light') {
      themeStyle.value = AppThemeStyle.light;
    } else {
      themeStyle.value = AppThemeStyle.dark;
    }

    if (p.containsKey('winter_mode')) {
      winterMode.value = p.getBool('winter_mode') ?? false;
    } else {
      winterMode.value = _isWinterSeason(DateTime.now());
    }
    _bump();
  }

  static Future<void> toggleFav(String path) async {
    final s = {...favorites.value};
    if (!s.add(path)) s.remove(path);
    favorites.value = s;
    final p = await SharedPreferences.getInstance();
    await p.setStringList('favs', s.toList());
  }

  static Future<void> setScale(double v) async {
    final clamped = v.clamp(0.8, 1.8);
    textScale.value = clamped;
    final p = await SharedPreferences.getInstance();
    await p.setDouble('scale', clamped);
  }

  static Future<void> setContrast(bool v) async {
    contrast.value = v;
    _bump();
    final p = await SharedPreferences.getInstance();
    await p.setBool('contrast', v);
  }

  static Future<void> setThemeStyle(AppThemeStyle style) async {
    themeStyle.value = style;
    _bump();
    final p = await SharedPreferences.getInstance();
    await p.setString('theme_style', style == AppThemeStyle.light ? 'light' : 'dark');
  }

  static Future<void> setWinterMode(bool v) async {
    winterMode.value = v;
    _bump();
    final p = await SharedPreferences.getInstance();
    await p.setBool('winter_mode', v);
  }
}
