import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../featured_service.dart';
import '../fiche_service.dart';
import '../quiz_data.dart';
import 'ai_prompt_builder.dart';

/// Authenticated GitHub Contents API helper for the MPF30 team admin panel.
/// Never embeds any secret or password in source code: each admin authenticates
/// with a fine-grained GitHub PAT scoped to `ntc30/fiches-reflexes-app`
/// (`Contents: Read and write`).
class GitHubAdminService {
  static const _tokenKey = 'admin_github_pat';
  static String? _sessionToken;
  static String? _sessionLogin;

  static String? get token => _sessionToken;
  static String? get login => _sessionLogin;
  static bool get isAuthenticated => _sessionToken != null && _sessionToken!.isNotEmpty;

  static Map<String, String> _headers(String pat) => {
        'Accept': 'application/vnd.github+json',
        'Authorization': 'Bearer $pat',
        'Content-Type': 'application/json',
        'X-GitHub-Api-Version': '2022-11-28',
      };

  /// Restores a previously remembered token on this device if the admin opted in.
  static Future<bool> tryRestoreSavedToken() async {
    if (isAuthenticated) return true;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_tokenKey);
    if (saved == null || saved.isEmpty) return false;
    try {
      return await signIn(saved, rememberOnDevice: true);
    } catch (_) {
      return false;
    }
  }

  /// Verifies the PAT directly against GitHub and checks write permission on
  /// `ntc30/fiches-reflexes-app`.
  static Future<bool> signIn(
    String pat, {
    required bool rememberOnDevice,
  }) async {
    final trimmed = pat.trim();
    if (trimmed.isEmpty) return false;

    final repoRes = await http
        .get(
          Uri.parse('https://api.github.com/repos/$owner/$repo'),
          headers: _headers(trimmed),
        )
        .timeout(const Duration(seconds: 10));
    if (repoRes.statusCode != 200) {
      throw Exception('Jeton refusé par GitHub (HTTP ${repoRes.statusCode}).');
    }
    final repoJson = jsonDecode(repoRes.body) as Map<String, dynamic>;
    final perms = repoJson['permissions'] as Map<String, dynamic>?;
    final canPush = perms?['push'] == true || perms?['admin'] == true;
    if (!canPush) {
      throw Exception(
        'Ce jeton n’a pas le droit d’écriture (Contents: Read and write) sur $owner/$repo.',
      );
    }

    String? login;
    try {
      final userRes = await http
          .get(
            Uri.parse('https://api.github.com/user'),
            headers: _headers(trimmed),
          )
          .timeout(const Duration(seconds: 8));
      if (userRes.statusCode == 200) {
        login = (jsonDecode(userRes.body) as Map<String, dynamic>)['login'] as String?;
      }
    } catch (_) {}

    _sessionToken = trimmed;
    _sessionLogin = login ?? 'Équipe MPF30';

    final prefs = await SharedPreferences.getInstance();
    if (rememberOnDevice) {
      await prefs.setString(_tokenKey, trimmed);
    } else {
      await prefs.remove(_tokenKey);
    }
    return true;
  }

  static Future<void> signOut() async {
    _sessionToken = null;
    _sessionLogin = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  static Future<String?> _getExistingSha(String path, String pat) async {
    final res = await http
        .get(
          Uri.parse('https://api.github.com/repos/$owner/$repo/contents/$path?ref=$branch'),
          headers: _headers(pat),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      return (jsonDecode(res.body) as Map<String, dynamic>)['sha'] as String?;
    }
    return null;
  }

  static Future<void> _putFileBytes({
    required String path,
    required Uint8List bytes,
    required String commitMessage,
  }) async {
    final pat = _sessionToken;
    if (pat == null || pat.isEmpty) {
      throw Exception('Session administrateur non authentifiée.');
    }
    final sha = await _getExistingSha(path, pat);
    final body = <String, dynamic>{
      'message': commitMessage,
      'branch': branch,
      'content': base64Encode(bytes),
      if (sha != null) 'sha': sha,
    };
    final res = await http
        .put(
          Uri.parse('https://api.github.com/repos/$owner/$repo/contents/$path'),
          headers: _headers(pat),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Échec GitHub sur $path (HTTP ${res.statusCode}).');
    }
  }

  static Future<void> publishFeatured(FeaturedItem item) async {
    final pretty = const JsonEncoder.withIndent('  ').convert(item.toJson());
    await _putFileBytes(
      path: FeaturedService.filePath,
      bytes: Uint8List.fromList(utf8.encode('$pretty\n')),
      commitMessage: 'chore(featured): mise à jour mise en avant (${item.title})',
    );
    FeaturedService.setMemory(item);
  }

  static Future<void> publishFicheAndQuiz({
    required AiFichePayload payload,
    Uint8List? videoBytes,
    String? videoUploadName,
  }) async {
    if (videoBytes != null && videoBytes.isNotEmpty) {
      final name = (videoUploadName ?? payload.videoFilename).trim();
      if (name.isNotEmpty) {
        if (videoBytes.lengthInBytes > 20 * 1024 * 1024) {
          throw Exception(
            'Vidéo trop lourde (> 20 Mo) pour un envoi direct depuis l’app. Ajoutez-la manuellement dans fiches/videos/.',
          );
        }
        await _putFileBytes(
          path: 'fiches/videos/$name',
          bytes: videoBytes,
          commitMessage: 'feat(video): ajout vidéo $name',
        );
      }
    }

    await _putFileBytes(
      path: payload.fichePath,
      bytes: Uint8List.fromList(utf8.encode('${payload.markdown.trim()}\n')),
      commitMessage: 'feat(fiche): ajout ${payload.title}',
    );

    final quizPretty =
        const JsonEncoder.withIndent('  ').convert(payload.quiz.toJson());
    await _putFileBytes(
      path: payload.quizPath,
      bytes: Uint8List.fromList(utf8.encode('$quizPretty\n')),
      commitMessage: 'feat(quiz): ajout quiz ${payload.quiz.title}',
    );

    registerDynamicQuiz(payload.quiz);
    FicheService.clearMemoryCache();
  }

  static Future<void> updateExistingFiche({
    required Fiche fiche,
    required String markdown,
    FicheQuiz? quiz,
  }) async {
    await _putFileBytes(
      path: fiche.path,
      bytes: Uint8List.fromList(utf8.encode('${markdown.trim()}\n')),
      commitMessage: 'chore(fiche): mise à jour ${fiche.title}',
    );
    if (quiz != null) {
      final quizPretty =
          const JsonEncoder.withIndent('  ').convert(quiz.toJson());
      await _putFileBytes(
        path: 'data/quizzes/${quiz.id}.json',
        bytes: Uint8List.fromList(utf8.encode('$quizPretty\n')),
        commitMessage: 'chore(quiz): mise à jour quiz ${quiz.title}',
      );
      registerDynamicQuiz(quiz);
    }
    FicheService.clearMemoryCache();
  }

  static Future<void> deleteFiche(Fiche fiche) async {
    final pat = _sessionToken;
    if (pat == null || pat.isEmpty) {
      throw Exception('Session administrateur non authentifiée.');
    }
    final sha = await _getExistingSha(fiche.path, pat);
    if (sha == null) {
      throw Exception('Fiche introuvable sur GitHub (${fiche.path}).');
    }
    final res = await http
        .delete(
          Uri.parse('https://api.github.com/repos/$owner/$repo/contents/${fiche.path}'),
          headers: _headers(pat),
          body: jsonEncode({
            'message': 'chore(fiche): suppression ${fiche.title}',
            'branch': branch,
            'sha': sha,
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw Exception('Échec suppression sur GitHub (HTTP ${res.statusCode}).');
    }
    FicheService.clearMemoryCache();
  }
}
