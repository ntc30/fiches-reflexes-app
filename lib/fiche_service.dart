import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const owner = 'ntc30';
const repo = 'fiches-reflexes-app';
const branch = 'main';

String _fold(String s) {
  const m = {'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'à': 'a', 'â': 'a', 'î': 'i', 'ï': 'i', 'ô': 'o', 'ù': 'u', 'û': 'u', 'ü': 'u', 'ç': 'c'};
  var o = s.toLowerCase();
  m.forEach((k, v) => o = o.replaceAll(k, v));
  return o;
}

int naturalCompare(String a, String b) {
  final re = RegExp(r'\d+|\D+');
  final x = re.allMatches(_fold(a)).map((m) => m[0]!).toList();
  final y = re.allMatches(_fold(b)).map((m) => m[0]!).toList();
  for (var i = 0; i < x.length && i < y.length; i++) {
    final nx = int.tryParse(x[i]);
    final ny = int.tryParse(y[i]);
    final c = (nx != null && ny != null) ? nx.compareTo(ny) : x[i].compareTo(y[i]);
    if (c != 0) return c;
  }
  return x.length.compareTo(y.length);
}

class Fiche {
  final String category, path;
  Fiche(this.category, this.path);
  String get title => path.split('/').last.replaceAll('.md', '').replaceAll('-', ' ').replaceAll('_', ' ');
  String get rawUrl => 'https://raw.githubusercontent.com/$owner/$repo/$branch/${path.split('/').map(Uri.encodeComponent).join('/')}';
}

class FicheService {
  static Future<Map<String, List<Fiche>>> loadIndex() async {
    final prefs = await SharedPreferences.getInstance();
    List paths;
    try {
      final r = await http.get(Uri.parse('https://api.github.com/repos/$owner/$repo/git/trees/$branch?recursive=1')).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      paths = (jsonDecode(r.body)['tree'] as List).where((e) => e['type'] == 'blob').map((e) => e['path']).toList();
      await prefs.setString('index', jsonEncode(paths));
    } catch (_) {
      final cached = prefs.getString('index');
      if (cached == null) rethrow;
      paths = jsonDecode(cached);
    }
    final map = <String, List<Fiche>>{};
    for (final p in paths.cast<String>()) {
      final parts = p.split('/');
      if (parts.length == 3 && parts[0] == 'fiches' && p.endsWith('.md')) {
        map.putIfAbsent(parts[1], () => []).add(Fiche(parts[1], p));
      }
    }
    for (final l in map.values) {
      l.sort((a, b) => naturalCompare(a.title, b.title));
    }
    return Map.fromEntries(map.entries.toList()..sort((a, b) => naturalCompare(a.key, b.key)));
  }

  static Future<String> loadContent(Fiche f) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'fiche_${f.path}';
    try {
      final r = await http.get(Uri.parse(f.rawUrl)).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      final body = utf8.decode(r.bodyBytes);
      await prefs.setString(key, body);
      return body;
    } catch (_) {
      final c = prefs.getString(key);
      if (c == null) rethrow;
      return c;
    }
  }

  static Future<Map<String, String>> loadAll(List<Fiche> list) async {
    final out = <String, String>{};
    await Future.wait(list.map((f) async {
      try {
        out[f.path] = await loadContent(f);
      } catch (_) {}
    }));
    return out;
  }

  static Future<String?> loadDate(Fiche f) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'date_${f.path}';
    try {
      final url = 'https://api.github.com/repos/$owner/$repo/commits?sha=$branch&per_page=1&path=${Uri.encodeQueryComponent(f.path)}';
      final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      final list = jsonDecode(r.body) as List;
      if (list.isEmpty) throw Exception('vide');
      final d = list.first['commit']['committer']['date'] as String;
      final dt = DateTime.parse(d).toLocal();
      final s = '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
      await prefs.setString(key, s);
      return s;
    } catch (_) {
      return prefs.getString(key);
    }
  }
}
