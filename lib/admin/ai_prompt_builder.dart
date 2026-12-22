import 'dart:convert';
import '../quiz_data.dart';

class AiFichePayload {
  final int version;
  final String slug;
  final String title;
  final String subtitle;
  final String videoFilename;
  final String markdown;
  final FicheQuiz quiz;

  const AiFichePayload({
    required this.version,
    required this.slug,
    required this.title,
    required this.subtitle,
    required this.videoFilename,
    required this.markdown,
    required this.quiz,
  });

  String get fichePath => 'fiches/$slug.md';
  String get quizPath => 'data/quizzes/${quiz.id}.json';
  String get videoPath => 'fiches/videos/$videoFilename';
}

/// Builds a copy-paste-ready prompt for any personal LLM (ChatGPT, Claude,
/// Gemini, etc.) following the exact Clic30 fiche + quiz structure derived from
/// the 5 official MPF30 fiches.
String buildAiFichePrompt({
  required String rawSourceText,
  required String suggestedTitle,
  required String videoFilename,
}) {
  final cleanVideo = videoFilename.trim();
  final videoLine = cleanVideo.isNotEmpty
      ? '[▶️ Visionner la vidéo explicative](videos/$cleanVideo)'
      : '(pas de vidéo fournie : omit la section vidéo)';

  final safeTitle = suggestedTitle.trim().isNotEmpty
      ? suggestedTitle.trim()
      : 'Titre de la fiche';

  return '''
Tu es un expert en prévention jeunesse (Gendarmerie nationale / MPF30).
À partir des notes brutes ci-dessous, génère UNE fiche réflexe Clic30 structurée et son quiz associé.

RÈGLES STRICTES DE FORMAT :
1. Réponds UNIQUEMENT avec un objet JSON valide (pas de texte avant ou après).
2. Respecte exactement la structure des 5 fiches existantes (Addictions, Discriminations, Harcèlement, Les Violences, Prostitution) :
   - Titre H1 : `# <emoji> <Titre> : <slogan percutant>`
   - Citation d'accroche : `> 💡 **<message clé court>**`
   - Séparateurs `---` entre les grandes sections
   - Section vidéo (si une vidéo est indiquée) :
     `## 📽️ Vidéo de sensibilisation`
     `$videoLine`
   - Utilise des titres `## ` compatibles avec les onglets automatiques de l'application :
     • Essentiel : `## ❓ Qu'est-ce que...`, `## 📋 Les différentes formes` (tableau Markdown), `## 💔 Les conséquences` / `## ☠️ Les risques`
     • Agir : `## ⚠️ Les signes qui doivent alerter`, `## ✅ Les bons réflexes` (OU `## 🙋 Si tu es victime` et `## 👀 Si tu es témoin` si pertinent)
     • Aide : `## 🚨 En parler, c'est déjà agir !` (tableau Contact / Rôle avec numéros réels français : 17, 114, 119, 3018, 3114, 3919, 3928, Ma Sécurité, CSAPA/Ekko si pertinents) + `🔗 **Ressources complémentaires en ligne :**`
     • Slogan final : `## 🌟 <phrase de conclusion>`
   - Ton bienveillant, clair, adapté aux collégiens et lycéens (phrases courtes, listes à puces).
   - Aucune info inventée : ne cite que des numéros et liens officiels fiables présents dans les notes ou reconnus nationalement.
3. Génère un quiz de **3 questions** pertinentes (3 choix par question, `correctIndex` entre `0` et `2`, explication courte et rassurante).
4. `slug` doit contenir uniquement lettres ASCII, chiffres et tirets (ex: `Reseaux-Sociaux`), sans `.md`.
5. `quiz.id` en minuscules sans accents ni espaces (ex: `reseaux-sociaux`).

MODÈLE JSON EXACT À PRODUIRE :
```json
{
  "version": 1,
  "slug": "Nom-De-La-Fiche",
  "title": "$safeTitle",
  "subtitle": "2 à 4 mots max",
  "videoFilename": "$cleanVideo",
  "markdown": "# 🛡️ ...\\n\\n> 💡 **...**\\n\\n---\\n\\n...",
  "quiz": {
    "id": "nom-de-la-fiche",
    "title": "$safeTitle",
    "keyword": "mot-cle-court-sans-accent",
    "questions": [
      {
        "question": "Question 1 ?",
        "options": ["Choix A", "Choix B", "Choix C"],
        "correctIndex": 1,
        "explanation": "Explication courte et claire."
      },
      {
        "question": "Question 2 ?",
        "options": ["Choix A", "Choix B", "Choix C"],
        "correctIndex": 0,
        "explanation": "Explication courte et claire."
      },
      {
        "question": "Question 3 ?",
        "options": ["Choix A", "Choix B", "Choix C"],
        "correctIndex": 2,
        "explanation": "Explication courte et claire."
      }
    ]
  }
}
```

VIDÉO ASSOCIÉE : ${cleanVideo.isEmpty ? 'aucune' : cleanVideo}
TITRE SOUHAITÉ : $safeTitle

NOTES BRUTES (ODT / DOCUMENT NON FORMALISÉ) :
"""
${rawSourceText.trim()}
"""
''';
}

/// Builds a copy-paste-ready prompt asking an external LLM to update an
/// existing Clic30 fiche (and its quiz) according to [changeRequest].
String buildAiModifyPrompt({
  required String existingSlug,
  required String existingTitle,
  required String existingMarkdown,
  required FicheQuiz? existingQuiz,
  required String changeRequest,
}) {
  final quizJson = existingQuiz == null
      ? jsonEncode({
          'id': existingSlug.toLowerCase(),
          'title': existingTitle,
          'keyword': existingSlug.toLowerCase().split('-').first,
          'questions': [
            {
              'question': 'Question 1 ?',
              'options': ['Choix A', 'Choix B', 'Choix C'],
              'correctIndex': 0,
              'explanation': 'Explication courte.',
            }
          ],
        })
      : const JsonEncoder.withIndent('  ').convert(existingQuiz.toJson());

  return '''
Tu es un expert en prévention jeunesse (Gendarmerie nationale / MPF30).
Modifie la fiche Clic30 existante ci-dessous en appliquant UNIQUEMENT la demande de modification indiquée.
Conserve le même `slug` ("$existingSlug"), la structure Markdown compatible onglets (Essentiel / Victime / Témoin / Agir / Aide), les emojis, les tableaux et le ton adapté aux jeunes.

DEMANDE DE MODIFICATION :
"""
${changeRequest.trim()}
"""

Réponds UNIQUEMENT avec un objet JSON valide respectant ce format :
```json
{
  "version": 1,
  "slug": "$existingSlug",
  "title": "$existingTitle",
  "subtitle": "2 à 4 mots max",
  "videoFilename": "",
  "markdown": "<markdown complet mis à jour>",
  "quiz": $quizJson
}
```

MARKDOWN ACTUEL DE LA FICHE :
"""
${existingMarkdown.trim()}
"""
''';
}

String _stripJsonFences(String raw) {
  var s = raw.trim();
  final fenceMatch = RegExp(r'```(?:json)?\s*([\s\S]*?)```', caseSensitive: false).firstMatch(s);
  if (fenceMatch != null) {
    return fenceMatch.group(1)!.trim();
  }
  final firstBrace = s.indexOf('{');
  final lastBrace = s.lastIndexOf('}');
  if (firstBrace >= 0 && lastBrace > firstBrace) {
    return s.substring(firstBrace, lastBrace + 1).trim();
  }
  return s;
}

/// Strictly parses and validates the JSON response returned by an external AI.
AiFichePayload parseAiFicheJson(String rawInput) {
  final cleaned = _stripJsonFences(rawInput);
  final decoded = jsonDecode(cleaned);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('La réponse doit être un objet JSON.');
  }

  final version = (decoded['version'] as num?)?.toInt() ?? 1;
  final slug = (decoded['slug'] as String? ?? '').trim();
  if (!RegExp(r'^[A-Za-z0-9-]+$').hasMatch(slug)) {
    throw const FormatException(
      'Champ "slug" invalide : utilisez uniquement lettres sans accent, chiffres et tirets (ex: Reseaux-Sociaux).',
    );
  }

  final title = (decoded['title'] as String? ?? '').trim();
  if (title.isEmpty) {
    throw const FormatException('Champ "title" manquant ou vide.');
  }

  final subtitle = (decoded['subtitle'] as String? ?? '').trim();
  final videoFilename = (decoded['videoFilename'] as String? ?? '').trim();
  if (videoFilename.isNotEmpty &&
      (videoFilename.contains('/') ||
          videoFilename.contains('\\') ||
          !RegExp(r'^[A-Za-z0-9._-]+\.(?:mp4|m4v|mov|webm)$', caseSensitive: false)
              .hasMatch(videoFilename))) {
    throw const FormatException(
      'Champ "videoFilename" invalide (ex: reseaux-sociaux.mp4).',
    );
  }

  final markdown = (decoded['markdown'] as String? ?? '').trim();
  if (markdown.length < 40) {
    throw const FormatException('Champ "markdown" manquant ou trop court.');
  }

  final quizMap = decoded['quiz'];
  if (quizMap is! Map<String, dynamic>) {
    throw const FormatException('Champ "quiz" manquant.');
  }
  final quiz = FicheQuiz.fromJson(quizMap);
  if (!RegExp(r'^[a-z0-9-]+$').hasMatch(quiz.id)) {
    throw const FormatException(
      'Champ "quiz.id" invalide (minuscules, chiffres, tirets uniquement).',
    );
  }
  if (quiz.keyword.trim().isEmpty) {
    throw const FormatException('Champ "quiz.keyword" manquant.');
  }
  if (quiz.questions.isEmpty) {
    throw const FormatException('Le quiz doit contenir au moins 1 question.');
  }
  for (var i = 0; i < quiz.questions.length; i++) {
    final q = quiz.questions[i];
    if (q.question.isEmpty || q.options.length < 2) {
      throw FormatException('Question ${i + 1} incomplète.');
    }
    if (q.correctIndex < 0 || q.correctIndex >= q.options.length) {
      throw FormatException('Question ${i + 1} : correctIndex hors limites.');
    }
    if (q.explanation.isEmpty) {
      throw FormatException('Question ${i + 1} : explication manquante.');
    }
  }

  return AiFichePayload(
    version: version,
    slug: slug,
    title: title,
    subtitle: subtitle,
    videoFilename: videoFilename,
    markdown: markdown,
    quiz: quiz,
  );
}
