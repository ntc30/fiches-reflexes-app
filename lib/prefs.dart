import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Prefs {
  static final favorites = ValueNotifier<Set<String>>({});
  static final textScale = ValueNotifier<double>(1.0);
  static final contrast = ValueNotifier<bool>(false);

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    favorites.value = (p.getStringList('favs') ?? []).toSet();
    textScale.value = (p.getDouble('scale') ?? 1.0).clamp(0.8, 1.8);
    contrast.value = p.getBool('contrast') ?? false;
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
    final p = await SharedPreferences.getInstance();
    await p.setBool('contrast', v);
  }
}
