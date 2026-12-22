import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'fiche_service.dart';

String dayKey(DateTime dt) =>
    '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

String monthKey(DateTime dt) =>
    '${dt.year}-${dt.month.toString().padLeft(2, '0')}';

class AppStatsSnapshot {
  final int appOpensTotal;
  final Map<String, int> appOpensByMonth;
  final Map<String, int> appOpensByDay;
  final Map<String, int> ficheViews;
  final Map<String, Map<String, int>> ficheViewsByMonth;
  final Map<String, Map<String, int>> ficheViewsByDay;
  final Map<String, int> quizRuns;
  final Map<String, int> quizScoreSum;
  final Map<String, int> quizMaxSum;
  final int ttsPlays;
  final int emergencyOpens;
  final String? trackingSince;

  const AppStatsSnapshot({
    required this.appOpensTotal,
    required this.appOpensByMonth,
    required this.appOpensByDay,
    required this.ficheViews,
    required this.ficheViewsByMonth,
    required this.ficheViewsByDay,
    required this.quizRuns,
    required this.quizScoreSum,
    required this.quizMaxSum,
    required this.ttsPlays,
    required this.emergencyOpens,
    this.trackingSince,
  });

  int appOpensForMonth(DateTime dt) => appOpensByMonth[monthKey(dt)] ?? 0;
  int appOpensForDay(DateTime dt) => appOpensByDay[dayKey(dt)] ?? 0;

  int get totalFicheViews => ficheViews.values.fold(0, (a, b) => a + b);

  int ficheViewsTotalForMonth(DateTime dt) =>
      (ficheViewsByMonth[monthKey(dt)] ?? const {}).values.fold(0, (a, b) => a + b);

  int ficheViewsTotalForDay(DateTime dt) =>
      (ficheViewsByDay[dayKey(dt)] ?? const {}).values.fold(0, (a, b) => a + b);

  Map<String, int> ficheMapForMonth(DateTime dt) =>
      ficheViewsByMonth[monthKey(dt)] ?? const {};

  Map<String, int> ficheMapForDay(DateTime dt) =>
      ficheViewsByDay[dayKey(dt)] ?? const {};

  int get totalQuizRuns => quizRuns.values.fold(0, (a, b) => a + b);

  double? averagePercentFor(String quizId) {
    final max = quizMaxSum[quizId] ?? 0;
    if (max <= 0) return null;
    final sum = quizScoreSum[quizId] ?? 0;
    return (sum / max) * 100.0;
  }

  Map<String, dynamic> toJson() => {
        'exportedAt': DateTime.now().toIso8601String(),
        if (trackingSince != null) 'trackingSince': trackingSince,
        'appOpensTotal': appOpensTotal,
        'appOpensByMonth': appOpensByMonth,
        'appOpensByDay': appOpensByDay,
        'totalFicheViews': totalFicheViews,
        'ficheViews': ficheViews,
        'ficheViewsByMonth': ficheViewsByMonth,
        'ficheViewsByDay': ficheViewsByDay,
        'totalQuizRuns': totalQuizRuns,
        'quizRuns': quizRuns,
        'quizScoreSum': quizScoreSum,
        'quizMaxSum': quizMaxSum,
        'ttsPlays': ttsPlays,
        'emergencyOpens': emergencyOpens,
      };
}

/// Anonymous, GDPR-friendly consultation statistics (no personal identifiers).
/// Local device counters track total / monthly / daily activity, while
/// [loadTotalApkDownloads] fetches the global APK download count from GitHub.
class StatsService {
  static const _opensTotalKey = 'stats_opens_total';
  static const _opensMonthKey = 'stats_opens_month';
  static const _opensDayKey = 'stats_opens_day';
  static const _viewsKey = 'stats_fiche_views';
  static const _viewsMonthKey = 'stats_fiche_views_month';
  static const _viewsDayKey = 'stats_fiche_views_day';
  static const _quizRunsKey = 'stats_quiz_runs';
  static const _quizScoreKey = 'stats_quiz_score_sum';
  static const _quizMaxKey = 'stats_quiz_max_sum';
  static const _ttsKey = 'stats_tts_plays';
  static const _emergencyKey = 'stats_emergency_opens';
  static const _sinceKey = 'stats_since';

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

  static Map<String, Map<String, int>> _readNestedMap(
    SharedPreferences prefs,
    String key,
  ) {
    final raw = prefs.getString(key);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (period, inner) => MapEntry(
          period,
          (inner as Map<String, dynamic>)
              .map((k, v) => MapEntry(k, (v as num).toInt())),
        ),
      );
    } catch (_) {
      return {};
    }
  }

  static Future<void> _ensureSince(SharedPreferences prefs, DateTime now) async {
    if (!prefs.containsKey(_sinceKey)) {
      await prefs.setString(_sinceKey, dayKey(now));
    }
  }

  static Future<void> recordAppOpen({DateTime? now}) async {
    final dt = now ?? DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await _ensureSince(prefs, dt);

    await prefs.setInt(_opensTotalKey, (prefs.getInt(_opensTotalKey) ?? 0) + 1);

    final mMap = _readMap(prefs, _opensMonthKey);
    final mk = monthKey(dt);
    mMap[mk] = (mMap[mk] ?? 0) + 1;
    await prefs.setString(_opensMonthKey, jsonEncode(mMap));

    final dMap = _readMap(prefs, _opensDayKey);
    final dk = dayKey(dt);
    dMap[dk] = (dMap[dk] ?? 0) + 1;
    // Keep last 90 days only to stay lightweight.
    if (dMap.length > 90) {
      final keys = dMap.keys.toList()..sort();
      for (final old in keys.take(dMap.length - 90)) {
        dMap.remove(old);
      }
    }
    await prefs.setString(_opensDayKey, jsonEncode(dMap));
  }

  static Future<void> recordFicheView(String fichePath, {DateTime? now}) async {
    final dt = now ?? DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await _ensureSince(prefs, dt);

    final total = _readMap(prefs, _viewsKey);
    total[fichePath] = (total[fichePath] ?? 0) + 1;
    await prefs.setString(_viewsKey, jsonEncode(total));

    final byMonth = _readNestedMap(prefs, _viewsMonthKey);
    final mk = monthKey(dt);
    final mInner = byMonth.putIfAbsent(mk, () => {});
    mInner[fichePath] = (mInner[fichePath] ?? 0) + 1;
    await prefs.setString(_viewsMonthKey, jsonEncode(byMonth));

    final byDay = _readNestedMap(prefs, _viewsDayKey);
    final dk = dayKey(dt);
    final dInner = byDay.putIfAbsent(dk, () => {});
    dInner[fichePath] = (dInner[fichePath] ?? 0) + 1;
    if (byDay.length > 90) {
      final keys = byDay.keys.toList()..sort();
      for (final old in keys.take(byDay.length - 90)) {
        byDay.remove(old);
      }
    }
    await prefs.setString(_viewsDayKey, jsonEncode(byDay));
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
    await prefs.setString(_quizRunsKey, jsonEncode(runs));
    await prefs.setString(_quizScoreKey, jsonEncode(sums));
    await prefs.setString(_quizMaxKey, jsonEncode(maxs));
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
      appOpensTotal: prefs.getInt(_opensTotalKey) ?? 0,
      appOpensByMonth: _readMap(prefs, _opensMonthKey),
      appOpensByDay: _readMap(prefs, _opensDayKey),
      ficheViews: _readMap(prefs, _viewsKey),
      ficheViewsByMonth: _readNestedMap(prefs, _viewsMonthKey),
      ficheViewsByDay: _readNestedMap(prefs, _viewsDayKey),
      quizRuns: _readMap(prefs, _quizRunsKey),
      quizScoreSum: _readMap(prefs, _quizScoreKey),
      quizMaxSum: _readMap(prefs, _quizMaxKey),
      ttsPlays: prefs.getInt(_ttsKey) ?? 0,
      emergencyOpens: prefs.getInt(_emergencyKey) ?? 0,
      trackingSince: prefs.getString(_sinceKey),
    );
  }

  static Future<void> resetLocal() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in [
      _opensTotalKey,
      _opensMonthKey,
      _opensDayKey,
      _viewsKey,
      _viewsMonthKey,
      _viewsDayKey,
      _quizRunsKey,
      _quizScoreKey,
      _quizMaxKey,
      _ttsKey,
      _emergencyKey,
    ]) {
      await prefs.remove(k);
    }
    await prefs.setString(_sinceKey, dayKey(DateTime.now()));
  }

  /// Returns only the global total APK downloads across all GitHub Releases
  /// (without exposing individual CI build entries).
  static Future<int> loadTotalApkDownloads({String? token}) async {
    final headers = <String, String>{
      'Accept': 'application/vnd.github+json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    var total = 0;
    for (var page = 1; page <= 5; page++) {
      final r = await http
          .get(
            Uri.parse(
              'https://api.github.com/repos/$owner/$repo/releases?per_page=100&page=$page',
            ),
            headers: headers,
          )
          .timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      final list = (jsonDecode(r.body) as List).cast<Map<String, dynamic>>();
      for (final rel in list) {
        final assets =
            (rel['assets'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
        for (final a in assets) {
          total += (a['download_count'] as num?)?.toInt() ?? 0;
        }
      }
      if (list.length < 100) break;
    }
    return total;
  }
}
