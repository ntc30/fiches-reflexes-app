import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'fiche_service.dart';

class QuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const QuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> j) => QuizQuestion(
        question: (j['question'] as String).trim(),
        options: (j['options'] as List).map((e) => e.toString().trim()).toList(),
        correctIndex: (j['correctIndex'] as num).toInt(),
        explanation: (j['explanation'] as String).trim(),
      );

  Map<String, dynamic> toJson() => {
        'question': question,
        'options': options,
        'correctIndex': correctIndex,
        'explanation': explanation,
      };
}

class FicheQuiz {
  final String id;
  final String title;
  final String keyword;
  final List<QuizQuestion> questions;

  const FicheQuiz({
    required this.id,
    required this.title,
    required this.keyword,
    required this.questions,
  });

  factory FicheQuiz.fromJson(Map<String, dynamic> j) => FicheQuiz(
        id: (j['id'] as String).trim(),
        title: (j['title'] as String).trim(),
        keyword: (j['keyword'] as String).trim(),
        questions: (j['questions'] as List)
            .cast<Map<String, dynamic>>()
            .map(QuizQuestion.fromJson)
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'keyword': keyword,
        'questions': questions.map((q) => q.toJson()).toList(),
      };
}

const builtinFicheQuizzes = <FicheQuiz>[
  FicheQuiz(
    id: 'addictions',
    title: 'Addictions',
    keyword: 'addict',
    questions: [
      QuizQuestion(
        question: 'La « puff » est-elle sans risque parce qu’elle est aromatisée et colorée ?',
        options: [
          'Oui, c’est juste de la vapeur parfumée',
          'Non, elle contient souvent de la nicotine très addictive',
          'Non seulement si on en utilise plus de 5 par jour',
        ],
        correctIndex: 1,
        explanation:
            'Les arômes et les couleurs attirent, mais la puff contient souvent de la nicotine qui provoque une forte dépendance.',
      ),
      QuizQuestion(
        question: 'Lequel de ces comportements peut devenir une addiction sans produit ?',
        options: [
          'Faire du sport avec un club',
          'Les écrans ou les jeux d’argent de façon excessive',
          'Lire un livre avant de dormir',
        ],
        correctIndex: 1,
        explanation:
            'Les addictions sans produit concernent des comportements difficiles à contrôler comme les jeux d’argent ou les écrans.',
      ),
      QuizQuestion(
        question: 'Que faire si tu sens que tu perds le contrôle sur une consommation ?',
        options: [
          'Le cacher pour ne pas inquiéter',
          'En parler à un adulte de confiance ou à un professionnel sans honte',
          'Attendre que ça passe tout seul',
        ],
        correctIndex: 1,
        explanation:
            'Demander de l’aide (infirmier·e scolaire, médecin, CSAPA, Ekko) est un réflexe protecteur, jamais une honte.',
      ),
    ],
  ),
  FicheQuiz(
    id: 'discriminations',
    title: 'Discriminations',
    keyword: 'discrimin',
    questions: [
      QuizQuestion(
        question: 'Quel est le numéro national dédié aux discriminations ?',
        options: ['3018', '3928', '114'],
        correctIndex: 1,
        explanation:
            'Le 3928 est le numéro national d’information et d’accompagnement contre les discriminations.',
      ),
      QuizQuestion(
        question: 'Refuser un emploi à une fille uniquement parce que c’est une fille est :',
        options: [
          'Une discrimination directe',
          'Une simple préférence sans gravité',
          'Une discrimination indirecte',
        ],
        correctIndex: 0,
        explanation:
            'Quand une personne est ouvertement écartée pour un critère interdit par la loi, c’est une discrimination directe.',
      ),
      QuizQuestion(
        question: 'Tu es témoin d’une discrimination : quel est le bon réflexe ?',
        options: [
          'Rire pour détendre l’atmosphère',
          'Ne pas banaliser, soutenir la victime et conserver les preuves',
          'Partager la vidéo sur les réseaux pour montrer',
        ],
        correctIndex: 1,
        explanation:
            'Soutenir la victime, garder les preuves (captures, messages, témoins) et prévenir un adulte permet d’agir efficacement.',
      ),
    ],
  ),
  FicheQuiz(
    id: 'harcelement',
    title: 'Harcèlement',
    keyword: 'harcel',
    questions: [
      QuizQuestion(
        question: 'Quel numéro gratuit et anonyme appeler contre le harcèlement et le cyberharcèlement ?',
        options: ['3018', '3928', '15'],
        correctIndex: 0,
        explanation:
            'Le 3018 est gratuit, anonyme et confidentiel, accessible 7j/7 de 9 h à 23 h.',
      ),
      QuizQuestion(
        question: 'Tu reçois une photo humiliante d’un camarade. Que dois-tu faire ?',
        options: [
          'La transférer à un ami pour savoir qui c’est',
          'Ne pas partager, signaler le contenu et prévenir un adulte de confiance',
          'Répondre avec des insultes pour défendre la victime',
        ],
        correctIndex: 1,
        explanation:
            'Ne pas partager évite d’aggraver le harcèlement. Signaler et prévenir un adulte protège la victime.',
      ),
      QuizQuestion(
        question: 'Si tu es victime de harcèlement en ligne, quel réflexe aide le plus ?',
        options: [
          'Tout supprimer immédiatement sans trace',
          'Conserver les preuves, bloquer/signaler les auteurs et en parler',
          'Te venger avec un faux compte',
        ],
        correctIndex: 1,
        explanation:
            'Garder les captures d’écran et messages est essentiel pour bloquer et signaler les faits.',
      ),
    ],
  ),
  FicheQuiz(
    id: 'violences',
    title: 'Les Violences',
    keyword: 'violen',
    questions: [
      QuizQuestion(
        question: 'La violence se limite-t-elle aux coups physiques ?',
        options: [
          'Oui, seules les blessures comptent',
          'Non, elle peut aussi être verbale, psychologique, sexuelle ou économique',
          'Non, mais les paroles ne sont jamais graves',
        ],
        correctIndex: 1,
        explanation:
            'Insultes, menaces, manipulation, contrôle financier ou agressions sexuelles sont toutes des formes de violence.',
      ),
      QuizQuestion(
        question: 'Quel numéro permet d’alerter les secours par SMS en danger immédiat ?',
        options: ['114', '3919', '3114'],
        correctIndex: 0,
        explanation:
            'Le 114 permet de contacter les secours par SMS (personnes sourdes ou lorsqu’il est impossible de parler).',
      ),
      QuizQuestion(
        question: 'Que doit retenir une victime de violence ?',
        options: [
          'Le silence est parfois obligatoire',
          'Être victime n’est jamais une honte et demander de l’aide est une force',
          'Elle doit régler la situation seule',
        ],
        correctIndex: 1,
        explanation:
            'Aucune violence n’est acceptable. Le 119, le 3919 et le 17 sont là pour protéger et écouter.',
      ),
    ],
  ),
  FicheQuiz(
    id: 'prostitution',
    title: 'Prostitution',
    keyword: 'prostitut',
    questions: [
      QuizQuestion(
        question: 'Y a-t-il exploitation sexuelle seulement s’il y a de l’argent en jeu ?',
        options: [
          'Oui, sans argent ce n’est pas grave',
          'Non, un cadeau, un repas, un vêtement ou un service compte aussi comme contrepartie',
          'Seulement si la somme dépasse 100 €',
        ],
        correctIndex: 1,
        explanation:
            'Tout acte de nature sexuelle en échange d’un avantage matériel, d’un cadeau ou d’un service est une exploitation sexuelle.',
      ),
      QuizQuestion(
        question: 'Quel signe doit immédiatement alerter sur les réseaux sociaux ?',
        options: [
          'Un camarade qui demande les devoirs',
          'Un inconnu qui multiplie les compliments, offre des cadeaux et demande le secret',
          'Un compte officiel d’information jeunesse',
        ],
        correctIndex: 1,
        explanation:
            'La flatterie rapide, les cadeaux et la demande de secret sont des pièges classiques d’emprise.',
      ),
      QuizQuestion(
        question: 'Où échanger en ligne avec un policier ou un gendarme en cas de doute ?',
        options: [
          'Sur la plateforme Ma Sécurité',
          'Sur un groupe public des réseaux sociaux',
          'En envoyant un message privé à l’inconnu',
        ],
        correctIndex: 0,
        explanation:
            'Ma Sécurité (et le 119) permettent d’obtenir de l’aide confidentiellement et rapidement.',
      ),
    ],
  ),
];

/// Dynamic quizzes loaded from `data/quizzes/*.json` merged with built-ins.
final Map<String, FicheQuiz> _dynamicQuizzes = {};

List<FicheQuiz> get ficheQuizzes {
  final byId = <String, FicheQuiz>{
    for (final q in builtinFicheQuizzes) q.id: q,
    ..._dynamicQuizzes,
  };
  return byId.values.toList();
}

void registerDynamicQuiz(FicheQuiz quiz) {
  _dynamicQuizzes[quiz.id] = quiz;
}

/// Fetches any extra quizzes committed to `data/quizzes/*.json` on GitHub so
/// newly added fiches get live quizzes without recompiling the app.
Future<void> loadDynamicQuizzes({bool forceRefresh = false}) async {
  final prefs = await SharedPreferences.getInstance();
  const cacheKey = 'dynamic_quizzes_cache';
  const tsKey = 'dynamic_quizzes_ts';

  if (!forceRefresh) {
    final cached = prefs.getString(cacheKey);
    if (cached != null) {
      try {
        final list = (jsonDecode(cached) as List).cast<Map<String, dynamic>>();
        for (final j in list) {
          final q = FicheQuiz.fromJson(j);
          _dynamicQuizzes[q.id] = q;
        }
      } catch (_) {}
    }
    final ts = prefs.getInt(tsKey) ?? 0;
    if (DateTime.now().millisecondsSinceEpoch - ts <
        const Duration(minutes: 15).inMilliseconds) {
      return;
    }
  }

  try {
    final r = await http
        .get(Uri.parse('https://api.github.com/repos/$owner/$repo/contents/data/quizzes?ref=$branch'))
        .timeout(const Duration(seconds: 8));
    if (r.statusCode == 404) {
      await prefs.setInt(tsKey, DateTime.now().millisecondsSinceEpoch);
      return;
    }
    if (r.statusCode != 200) return;
    final items = (jsonDecode(r.body) as List).cast<Map<String, dynamic>>();
    final loaded = <FicheQuiz>[];
    for (final item in items) {
      final path = item['path'] as String?;
      if (path == null || !path.endsWith('.json')) continue;
      final res = await http
          .get(Uri.parse(rawUrlForPath(path)))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) continue;
      final q = FicheQuiz.fromJson(
        jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
      );
      _dynamicQuizzes[q.id] = q;
      loaded.add(q);
    }
    await prefs.setString(
      cacheKey,
      jsonEncode(loaded.map((q) => q.toJson()).toList()),
    );
    await prefs.setInt(tsKey, DateTime.now().millisecondsSinceEpoch);
  } catch (_) {}
}

FicheQuiz? quizForFiche(Fiche f) {
  final key = foldText('${f.stem} ${f.title}');
  for (final q in ficheQuizzes) {
    final kw = foldText(q.keyword);
    if (kw.isNotEmpty && key.contains(kw)) return q;
  }
  return null;
}

FicheQuiz pickDailyQuiz({DateTime? now}) {
  final list = ficheQuizzes;
  final n = now ?? DateTime.now();
  final idx = (n.year * 372 + n.month * 31 + n.day) % list.length;
  return list[idx];
}
