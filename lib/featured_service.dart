import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'fiche_service.dart';

enum FeaturedType { fiche, info }

class FeaturedItem {
  final FeaturedType type;
  final bool enabled;
  final String badge;
  final String? fichePath;
  final String title;
  final String note;
  final String? url;
  final String? buttonLabel;
  final String? updatedAt;

  const FeaturedItem({
    required this.type,
    required this.enabled,
    required this.badge,
    required this.title,
    required this.note,
    this.fichePath,
    this.url,
    this.buttonLabel,
    this.updatedAt,
  });

  factory FeaturedItem.fromJson(Map<String, dynamic> j) {
    final t = (j['type'] as String?)?.toLowerCase();
    return FeaturedItem(
      type: t == 'info' ? FeaturedType.info : FeaturedType.fiche,
      enabled: j['enabled'] as bool? ?? true,
      badge: (j['badge'] as String?)?.trim().isNotEmpty == true
          ? (j['badge'] as String).trim()
          : (t == 'info' ? 'INFO' : 'À LA UNE'),
      fichePath: j['fichePath'] as String?,
      title: (j['title'] as String?)?.trim() ?? '',
      note: (j['note'] as String?)?.trim() ?? '',
      url: (j['url'] as String?)?.trim().isNotEmpty == true
          ? (j['url'] as String).trim()
          : null,
      buttonLabel: (j['buttonLabel'] as String?)?.trim().isNotEmpty == true
          ? (j['buttonLabel'] as String).trim()
          : null,
      updatedAt: j['updatedAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type == FeaturedType.info ? 'info' : 'fiche',
        'enabled': enabled,
        'badge': badge,
        if (fichePath != null && fichePath!.isNotEmpty) 'fichePath': fichePath,
        'title': title,
        'note': note,
        if (url != null && url!.isNotEmpty) 'url': url,
        if (buttonLabel != null && buttonLabel!.isNotEmpty)
          'buttonLabel': buttonLabel,
        'updatedAt': updatedAt ?? DateTime.now().toIso8601String().split('T').first,
      };
}

class FeaturedService {
  static const filePath = 'data/featured.json';
  static const _cacheKey = 'featured_json_cache';
  static FeaturedItem? _mem;

  static void setMemory(FeaturedItem? item) => _mem = item;

  static Future<FeaturedItem?> load({bool forceRefresh = false}) async {
    if (!forceRefresh && _mem != null) return _mem;
    final prefs = await SharedPreferences.getInstance();
    try {
      final url = rawUrlForPath(filePath);
      final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      final body = utf8.decode(r.bodyBytes);
      await prefs.setString(_cacheKey, body);
      final item = FeaturedItem.fromJson(jsonDecode(body) as Map<String, dynamic>);
      _mem = item;
      return item;
    } catch (_) {
      final cached = prefs.getString(_cacheKey);
      if (cached == null) return _mem;
      try {
        final item = FeaturedItem.fromJson(jsonDecode(cached) as Map<String, dynamic>);
        _mem = item;
        return item;
      } catch (_) {
        return null;
      }
    }
  }
}
