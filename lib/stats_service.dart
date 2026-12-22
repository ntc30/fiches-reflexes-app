import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'fiche_service.dart';

class AppStatsSnapshot {
  final Map<String, int> ficheViews;
  final Map<String, int> quizRuns;
  final Map<String, int> quizScoreSum;
  final Map<String, int> quizMaxSum;
  final int ttsPlays;
  final int emergencyOpens;

  const AppStatsSnapshot({
    required this.ficheViews,
    required this.quizRuns,
    required this.quizScoreSum,
    required this.quizMaxSum,
    required this.ttsPlays,
    required this.emergencyOpens,
  });

  int get totalFicheViews => ficheViews.values.fold(0, (a, b) => a + b);
  int get totalQuizRuns => quizRuns.values.fold(0, (a, b) => a + b);

  double? averagePercentFor(String quizId) {
    final max = quizMaxSum[quizId] ?? 0;
    if (max <= 0) return null;
    final sum = quizScoreSum[quizId] ?? 0;
    return (sum / max) * 100.0;
  }

  Map<String, dynamic> toJson() => {
        'exportedAt': DateTime.now().toIso8601String(),
        'totalFicheViews': totalFicheViews,
        'totalQuizRuns': totalQuizRuns,
        'ttsPlays': ttsPlays,
        'emergencyOpens': emergencyOpens,
        'ficheViews': ficheViews,
        'quizRuns': quizRuns,
        'quizScoreSum': quizScoreSum,
        'quizMaxSum': quizMaxSum,
      };
}

class ReleaseStats {
  final int totalApkDownloads;
  final int releaseCount;
  final String? latestTag;
  final int latestDownloads;
  final List<({String tag, int downloads, String? publishedAt})> recent;

  const ReleaseStats({
    required this.totalApkDownloads,
    required this.releaseCount,
    required this.latestTag,
    required this.latestDownloads,
    required this.recent,
  });
}

/// Anonymous, GDPR-friendly consultation statistics stored locally on device,
/// complemented by live GitHub Release APK download counts for the team.
class StatsService {
  static const _viewsKey = 'stats_fiche_views';
  static const _quizRunsKey = 'stats_quiz_runs';
  static const _quizScoreKey = 'stats_quiz_score_sum';
  static const _quizMaxKey = 'stats_quiz_max_sum';
  static const _ttsKey = 'stats_tts_plays';
  static const _emergencyKey = 'stats_emergency_opens';

  static Map<String, int> _readMap(SharedPreferences prefs, String key) {
    final raw = prefs.getString(key);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  static Future<void> _writeMap(
    SharedPreferences prefs,
    String key,
    Map<String, int> map,
  ) =>
      prefs.setString(key, jsonEncode(map));

  static Future<void> recordFicheView(String fichePath) async {
    final prefs = await SharedPreferences.getInstance();
    final map = _readMap(prefs, _viewsKey);
    map[fichePath] = (map[fichePath] ?? 0) + 1;
    await _writeMap(prefs, _viewsKey, map);
  }

  static Future<void> recordQuizCompletion({
    required String quizId,
    required int score,
    required int total,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final runs = _readMap(prefs, _quizRunsKey);
    final sums = _readMap(prefs, _quizScoreKey);
    final maxs = _readMap(prefs, _quizMaxKey);
    runs[quizId] = (runs[quizId] ?? 0) + 1;
    sums[quizId] = (sums[quizId] ?? 0) + score;
    maxs[quizId] = (maxs[quizId] ?? 0) + total;
    await _writeMap(prefs, _quizRunsKey, runs);
    await _writeMap(prefs, _quizScoreKey, sums);
    await _writeMap(prefs, _quizMaxKey, maxs);
  }

  static Future<void> recordTtsPlay() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_ttsKey, (prefs.getInt(_ttsKey) ?? 0) + 1);
  }

  static Future<void> recordEmergencyOpen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_emergencyKey, (prefs.getInt(_emergencyKey) ?? 0) + 1);
  }

  static Future<AppStatsSnapshot> loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    return AppStatsSnapshot(
      ficheViews: _readMap(prefs, _viewsKey),
      quizRuns: _readMap(prefs, _quizRunsKey),
      quizScoreSum: _readMap(prefs, _quizScoreKey),
      quizMaxSum: _readMap(prefs, _quizMaxKey),
      ttsPlays: prefs.getInt(_ttsKey) ?? 0,
      emergencyOpens: prefs.getInt(_emergencyKey) ?? 0,
    );
  }

  static Future<void> resetLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_viewsKey);
    await prefs.remove(_quizRunsKey);
    await prefs.remove(_quizScoreKey);
    await prefs.remove(_quizMaxKey);
    await prefs.remove(_ttsKey);
    await prefs.remove(_emergencyKey);
  }

  static Future<ReleaseStats> loadGitHubReleaseStats({String? token}) async {
    final headers = <String, String>{
      'Accept': 'application/vnd.github+json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    final r = await http
        .get(
          Uri.parse('https://api.github.com/repos/$owner/$repo/releases?per_page=30'),
          headers: headers,
        )
        .timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    final list = (jsonDecode(r.body) as List).cast<Map<String, dynamic>>();

    var total = 0;
    final recent = <({String tag, int downloads, String? publishedAt})>[];
    for (final rel in list) {
      final tag = rel['tag_name'] as String? ?? 'release';
      final publishedAt = rel['published_at'] as String?;
      var count = 0;
      final assets = (rel['assets'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      for (final a in assets) {
        count += (a['download_count'] as num?)?.toInt() ?? 0;
      }
      total += count;
      if (recent.length < 8) {
        recent.add((tag: tag, downloads: count, publishedAt: publishedAt));
      }
    }

    return ReleaseStats(
      totalApkDownloads: total,
      releaseCount: list.length,
      latestTag: recent.isNotEmpty ? recent.first.tag : null,
      latestDownloads: recent.isNotEmpty ? recent.first.downloads : 0,
      recent: recent,
    );
  }
}
