import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const owner = 'ntc30';
const repo = 'fiches-reflexes-app';
const branch = 'main';

const _indexCacheTtl = Duration(minutes: 15);
const _indexKey = 'index_v2';
const _indexTimeKey = 'index_v2_ts';

const _imageExtensions = ['.webp', '.jpg', '.jpeg', '.png'];

String foldText(String s) {
  const m = {
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'à': 'a',
    'â': 'a',
    'î': 'i',
    'ï': 'i',
    'ô': 'o',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'œ': 'oe',
    'æ': 'ae',
  };
  var o = s.toLowerCase();
  m.forEach((k, v) => o = o.replaceAll(k, v));
  return o;
}

int naturalCompare(String a, String b) {
  final re = RegExp(r'\d+|\D+');
  final x = re.allMatches(foldText(a)).map((m) => m[0]!).toList();
  final y = re.allMatches(foldText(b)).map((m) => m[0]!).toList();
  for (var i = 0; i < x.length && i < y.length; i++) {
    final nx = int.tryParse(x[i]);
    final ny = int.tryParse(y[i]);
    final c = (nx != null && ny != null) ? nx.compareTo(ny) : x[i].compareTo(y[i]);
    if (c != 0) return c;
  }
  return x.length.compareTo(y.length);
}

String rawUrlForPath(String path) =>
    'https://raw.githubusercontent.com/$owner/$repo/$branch/${path.split('/').map(Uri.encodeComponent).join('/')}';

final RegExp _leadingDecorRe = RegExp(r'^[\p{S}\p{P}\p{Zs}\uFE0F\u200D]+', unicode: true);

/// Extracts a clean display title from the first `# H1` line of a Markdown fiche.
/// Strips leading emojis/punctuation and any subtitle after `:`.
String? extractTitleFromMarkdown(String md) {
  for (final line in md.split('\n')) {
    final trimmed = line.trim();
    if (!trimmed.startsWith('# ')) continue;
    var title = trimmed.substring(2).trim();
    title = title.replaceFirst(_leadingDecorRe, '').trim();
    final colon = title.indexOf(':');
    if (colon > 0) {
      title = title.substring(0, colon).trim();
    }
    if (title.isNotEmpty) return title;
  }
  return null;
}

/// Extracts short preview snippets (quote + key highlights) from a Markdown
/// fiche for lightweight animated card miniatures without downloading videos.
List<String> extractPreviewSnippets(String md) {
  final out = <String>[];
  for (final raw in md.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    String? candidate;
    if (line.startsWith('>')) {
      candidate = line.replaceFirst(RegExp(r'^>+\s*'), '');
    } else if (line.startsWith('- ✅') || line.startsWith('- 🔴') || line.startsWith('- ')) {
      candidate = line.substring(2).trim();
    }
    if (candidate == null) continue;
    // Strip markdown links/formatting and keep concise lines.
    candidate = candidate
        .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]+\)'), (m) => m[1] ?? '')
        .replaceAll(RegExp(r'[*_`#]'), '')
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
        .trim();
    if (candidate.length >= 12 && candidate.length <= 120) {
      out.add(candidate);
      if (out.length >= 3) break;
    }
  }
  return out;
}

final RegExp videoLineRegex = RegExp(
  r'^.*\]\(([^)\s]+\.(?:mp4|m4v|mov|webm))\).*$',
  multiLine: true,
  caseSensitive: false,
);

/// Returns all resolved video URLs referenced in [md].
List<String> extractVideoUrls(Fiche f, String md) {
  final base = Uri.parse(f.rawUrl);
  final out = <String>[];
  for (final m in videoLineRegex.allMatches(md)) {
    final raw = m[1];
    if (raw == null) continue;
    try {
      final u = Uri.parse(raw);
      out.add((u.hasScheme ? u : base.resolveUri(u)).toString());
    } catch (_) {}
  }
  return out;
}

class Fiche {
  final String path;
  final String? sha;
  final String? posterPath;
  final String? cachedTitle;

  const Fiche(
    this.path, {
    this.sha,
    this.posterPath,
    this.cachedTitle,
  });

  String get stem {
    final name = path.split('/').last;
    return name.endsWith('.md') ? name.substring(0, name.length - 3) : name;
  }

  String get fallbackTitle =>
      stem.replaceAll('-', ' ').replaceAll('_', ' ').trim();

  String get title => (cachedTitle != null && cachedTitle!.isNotEmpty)
      ? cachedTitle!
      : fallbackTitle;

  String get rawUrl => rawUrlForPath(path);

  String? get posterUrl => posterPath == null ? null : rawUrlForPath(posterPath!);

  String get githubPageUrl =>
      'https://github.com/$owner/$repo/blob/$branch/${path.split('/').map(Uri.encodeComponent).join('/')}';

  Fiche copyWith({String? sha, String? posterPath, String? cachedTitle}) => Fiche(
        path,
        sha: sha ?? this.sha,
        posterPath: posterPath ?? this.posterPath,
        cachedTitle: cachedTitle ?? this.cachedTitle,
      );

  Map<String, dynamic> toJson() => {
        'path': path,
        if (sha != null) 'sha': sha,
        if (posterPath != null) 'posterPath': posterPath,
        if (cachedTitle != null) 'cachedTitle': cachedTitle,
      };

  static Fiche fromJson(Map<String, dynamic> j) => Fiche(
        j['path'] as String,
        sha: j['sha'] as String?,
        posterPath: j['posterPath'] as String?,
        cachedTitle: j['cachedTitle'] as String?,
      );
}

class FicheService {
  static final Map<String, String> _memContent = {};
  static final Map<String, String> _memTitle = {};
  static final Map<String, bool> _memHasVideo = {};
  static final Map<String, String> _memDate = {};
  static List<Fiche>? _memList;

  static void clearMemoryCache() {
    _memContent.clear();
    _memTitle.clear();
    _memHasVideo.clear();
    _memDate.clear();
    _memList = null;
  }

  static String? cachedTitleOf(Fiche f) => _memTitle[f.path] ?? f.cachedTitle;
  static bool? cachedHasVideoOf(Fiche f) => _memHasVideo[f.path];
  static String? cachedContentOf(Fiche f) => _memContent[f.path];

  static String? _findPoster(String stem, Set<String> imagePaths) {
    final target = foldText(stem);
    for (final ext in _imageExtensions) {
      final candidate = 'fiches/images/$stem$ext';
      if (imagePaths.contains(candidate)) return candidate;
      for (final p in imagePaths) {
        final name = p.split('/').last.toLowerCase();
        if (name == '$target$ext') return p;
      }
    }
    return null;
  }

  static Future<List<Fiche>> _loadCachedIndex(SharedPreferences prefs) async {
    final raw = prefs.getString(_indexKey);
    if (raw != null) {
      final list = (jsonDecode(raw) as List)
          .cast<Map<String, dynamic>>()
          .map(Fiche.fromJson)
          .toList();
      return list;
    }
    // Backwards compatibility with older cache key
    final legacy = prefs.getString('index');
    if (legacy != null) {
      final paths = (jsonDecode(legacy) as List).cast<String>();
      return paths
          .where((p) => p.startsWith('fiches/') && p.endsWith('.md'))
          .map((p) => Fiche(p))
          .toList();
    }
    throw Exception('No cached index');
  }

  static List<Fiche> _hydrateAndSort(
      List<Fiche> list, SharedPreferences prefs) {
    final hydrated = list.map((f) {
      final t = _memTitle[f.path] ?? prefs.getString('title_${f.path}') ?? f.cachedTitle;
      if (t != null && t.isNotEmpty) _memTitle[f.path] = t;
      final hv = prefs.getBool('hasvid_${f.path}');
      if (hv != null) _memHasVideo[f.path] = hv;
      return f.copyWith(cachedTitle: t);
    }).toList();
    hydrated.sort((a, b) => naturalCompare(a.title, b.title));
    _memList = hydrated;
    return hydrated;
  }

  static Future<List<Fiche>> loadAllFiches({bool forceRefresh = false}) async {
    final prefs = await SharedPreferences.getInstance();

    if (!forceRefresh && _memList != null) {
      final ts = prefs.getInt(_indexTimeKey) ?? 0;
      final age = DateTime.now().millisecondsSinceEpoch - ts;
      if (age < _indexCacheTtl.inMilliseconds) {
        return _memList!;
      }
    }

    if (!forceRefresh) {
      final ts = prefs.getInt(_indexTimeKey) ?? 0;
      final age = DateTime.now().millisecondsSinceEpoch - ts;
      if (age < _indexCacheTtl.inMilliseconds && prefs.getString(_indexKey) != null) {
        return _hydrateAndSort(await _loadCachedIndex(prefs), prefs);
      }
    }

    try {
      final r = await http
          .get(Uri.parse('https://api.github.com/repos/$owner/$repo/git/trees/$branch?recursive=1'))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      final tree = (jsonDecode(r.body)['tree'] as List).cast<Map<String, dynamic>>();

      final imagePaths = <String>{};
      final mdEntries = <Map<String, dynamic>>[];
      for (final e in tree) {
        if (e['type'] != 'blob') continue;
        final p = e['path'] as String;
        if (p.startsWith('fiches/images/')) {
          imagePaths.add(p);
        } else if (p.startsWith('fiches/') && p.endsWith('.md')) {
          mdEntries.add(e);
        }
      }

      final list = mdEntries.map((e) {
        final p = e['path'] as String;
        final sha = e['sha'] as String?;
        final temp = Fiche(p, sha: sha);
        return Fiche(
          p,
          sha: sha,
          posterPath: _findPoster(temp.stem, imagePaths),
        );
      }).toList();

      await prefs.setString(_indexKey, jsonEncode(list.map((f) => f.toJson()).toList()));
      await prefs.setInt(_indexTimeKey, DateTime.now().millisecondsSinceEpoch);
      return _hydrateAndSort(list, prefs);
    } catch (_) {
      final cached = await _loadCachedIndex(prefs);
      return _hydrateAndSort(cached, prefs);
    }
  }

  static Future<String> loadContent(Fiche f, {bool forceRefresh = false}) async {
    if (!forceRefresh && _memContent.containsKey(f.path)) {
      return _memContent[f.path]!;
    }

    final prefs = await SharedPreferences.getInstance();
    final key = 'fiche_${f.path}';
    final shaKey = 'sha_${f.path}';
    final cachedBody = prefs.getString(key);
    final cachedSha = prefs.getString(shaKey);

    // If the git blob SHA from the tree matches our cached SHA, reuse without
    // making a network request.
    if (!forceRefresh && cachedBody != null && f.sha != null && cachedSha == f.sha) {
      _recordMeta(f, cachedBody, prefs);
      return cachedBody;
    }

    try {
      final r = await http.get(Uri.parse(f.rawUrl)).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      final body = utf8.decode(r.bodyBytes);
      await prefs.setString(key, body);
      if (f.sha != null) await prefs.setString(shaKey, f.sha!);
      _recordMeta(f, body, prefs);
      return body;
    } catch (_) {
      if (cachedBody == null) rethrow;
      _recordMeta(f, cachedBody, prefs);
      return cachedBody;
    }
  }

  static void _recordMeta(Fiche f, String body, SharedPreferences prefs) {
    _memContent[f.path] = body;
    final title = extractTitleFromMarkdown(body);
    if (title != null && title.isNotEmpty) {
      _memTitle[f.path] = title;
      prefs.setString('title_${f.path}', title);
    }
    final hasVideo = videoLineRegex.hasMatch(body);
    _memHasVideo[f.path] = hasVideo;
    prefs.setBool('hasvid_${f.path}', hasVideo);
  }

  /// Preloads all fiches so search is instant and offline access works reliably.
  static Future<Map<String, String>> loadAll(List<Fiche> list, {bool forceRefresh = false}) async {
    final out = <String, String>{};
    await Future.wait(list.map((f) async {
      try {
        out[f.path] = await loadContent(f, forceRefresh: forceRefresh);
      } catch (_) {}
    }));
    return out;
  }

  static Future<String?> loadDate(Fiche f, {bool forceRefresh = false}) async {
    if (!forceRefresh && _memDate.containsKey(f.path)) {
      return _memDate[f.path];
    }

    final prefs = await SharedPreferences.getInstance();
    final key = 'date_${f.path}';
    final shaKey = 'date_sha_${f.path}';
    final cachedDate = prefs.getString(key);
    final cachedSha = prefs.getString(shaKey);

    if (!forceRefresh && cachedDate != null && f.sha != null && cachedSha == f.sha) {
      _memDate[f.path] = cachedDate;
      return cachedDate;
    }

    try {
      final url =
          'https://api.github.com/repos/$owner/$repo/commits?sha=$branch&per_page=1&path=${Uri.encodeQueryComponent(f.path)}';
      final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      final list = jsonDecode(r.body) as List;
      if (list.isEmpty) throw Exception('vide');
      final d = list.first['commit']['committer']['date'] as String;
      final dt = DateTime.parse(d).toLocal();
      final s =
          '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
      await prefs.setString(key, s);
      if (f.sha != null) await prefs.setString(shaKey, f.sha!);
      _memDate[f.path] = s;
      return s;
    } catch (_) {
      return cachedDate;
    }
  }
}
