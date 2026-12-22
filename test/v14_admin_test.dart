import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:fiches_reflexes/admin/ai_prompt_builder.dart';
import 'package:fiches_reflexes/admin/odt_extractor.dart';
import 'package:fiches_reflexes/featured_service.dart';
import 'package:fiches_reflexes/stats_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FeaturedItem', () {
    test('round-trips fiche and info items', () {
      const f = FeaturedItem(
        type: FeaturedType.fiche,
        enabled: true,
        badge: 'À LA UNE',
        fichePath: 'fiches/Harcelement.md',
        title: 'Harcèlement',
        note: 'Appelez le 3018',
      );
      final back = FeaturedItem.fromJson(f.toJson());
      expect(back.type, FeaturedType.fiche);
      expect(back.fichePath, 'fiches/Harcelement.md');
      expect(back.badge, 'À LA UNE');

      const info = FeaturedItem(
        type: FeaturedType.info,
        enabled: true,
        badge: 'INFO',
        title: 'Semaine de prévention',
        note: 'Intervention dans les collèges du Gard.',
        url: 'https://www.masecurite.interieur.gouv.fr/',
        buttonLabel: 'Voir',
      );
      final infoBack = FeaturedItem.fromJson(info.toJson());
      expect(infoBack.type, FeaturedType.info);
      expect(infoBack.url, 'https://www.masecurite.interieur.gouv.fr/');
    });
  });

  group('AI Prompt & JSON parser', () {
    test('builds prompt containing raw notes and video filename', () {
      final prompt = buildAiFichePrompt(
        rawSourceText: 'Notes sur la sécurité des comptes Instagram.',
        suggestedTitle: 'Réseaux sociaux',
        videoFilename: 'reseaux.mp4',
      );
      expect(prompt, contains('reseaux.mp4'));
      expect(prompt, contains('Réseaux sociaux'));
      expect(prompt, contains('Notes sur la sécurité des comptes Instagram.'));
      expect(prompt, contains('"correctIndex"'));
    });

    test('builds modify prompt preserving existing slug and markdown', () {
      final prompt = buildAiModifyPrompt(
        existingSlug: 'Harcelement',
        existingTitle: 'Harcèlement',
        existingMarkdown: '# 🛑 Harcèlement\nContenu initial.',
        existingQuiz: null,
        changeRequest: 'Ajoute le numéro 3020',
      );
      expect(prompt, contains('Harcelement'));
      expect(prompt, contains('Ajoute le numéro 3020'));
      expect(prompt, contains('Contenu initial.'));
    });

    test('parses valid fenced JSON response', () {
      const raw = '''
Voici la fiche demandée :
```json
{
  "version": 1,
  "slug": "Reseaux-Sociaux",
  "title": "Réseaux sociaux",
  "subtitle": "Vie privée",
  "videoFilename": "reseaux.mp4",
  "markdown": "# 📱 Réseaux sociaux : Protège ta vie privée\\n\\n> 💡 **Réfléchis avant de poster !**\\n\\n## ✅ Les bons réflexes\\n- Active le compte privé",
  "quiz": {
    "id": "reseaux-sociaux",
    "title": "Réseaux sociaux",
    "keyword": "reseaux",
    "questions": [
      {
        "question": "Faut-il accepter un inconnu ?",
        "options": ["Oui", "Non", "Toujours"],
        "correctIndex": 1,
        "explanation": "Ne partage pas ta vie privée avec des inconnus."
      }
    ]
  }
}
```
''';
      final payload = parseAiFicheJson(raw);
      expect(payload.slug, 'Reseaux-Sociaux');
      expect(payload.fichePath, 'fiches/Reseaux-Sociaux.md');
      expect(payload.quizPath, 'data/quizzes/reseaux-sociaux.json');
      expect(payload.quiz.questions.length, 1);
    });

    test('rejects unsafe slug or invalid correctIndex', () {
      const badSlug = '''
{"version":1,"slug":"../hack","title":"X","subtitle":"","videoFilename":"","markdown":"1234567890123456789012345678901234567890123","quiz":{"id":"x","title":"X","keyword":"x","questions":[{"question":"Q?","options":["A","B"],"correctIndex":0,"explanation":"Ok"}]}}
''';
      expect(() => parseAiFicheJson(badSlug), throwsFormatException);

      const badIdx = '''
{"version":1,"slug":"Test-Ok","title":"X","subtitle":"","videoFilename":"","markdown":"1234567890123456789012345678901234567890123","quiz":{"id":"test-ok","title":"X","keyword":"x","questions":[{"question":"Q?","options":["A","B"],"correctIndex":5,"explanation":"Ok"}]}}
''';
      expect(() => parseAiFicheJson(badIdx), throwsFormatException);
    });
  });

  group('extractTextFromOdtBytes', () {
    test('extracts readable French text from ODT zip content.xml', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<office:document-content>
  <office:body><office:text>
    <text:h>Réseaux &amp; Vie privée</text:h>
    <text:p>Ne partage jamais ton mot de passe.</text:p>
    <text:list><text:list-item><text:p>Active la double authentification</text:p></text:list-item></text:list>
  </office:text></office:body>
</office:document-content>''';
      final archive = Archive();
      final xmlBytes = utf8.encode(xml);
      archive.addFile(ArchiveFile('content.xml', xmlBytes.length, xmlBytes));
      final zipped = Uint8List.fromList(ZipEncoder().encode(archive));

      final extracted = extractTextFromOdtBytes(zipped);
      expect(extracted, contains('Réseaux & Vie privée'));
      expect(extracted, contains('Ne partage jamais ton mot de passe.'));
      expect(extracted, contains('Active la double authentification'));
    });
  });

  group('AppStatsSnapshot', () {
    test('computes totals, period lookups, and quiz average percent', () {
      final now = DateTime(2026, 12, 22);
      const s = AppStatsSnapshot(
        appOpensTotal: 12,
        appOpensByMonth: {'2026-12': 7},
        appOpensByDay: {'2026-12-22': 3},
        ficheViews: {'fiches/Harcelement.md': 4, 'fiches/Addictions.md': 2},
        ficheViewsByMonth: {
          '2026-12': {'fiches/Harcelement.md': 3}
        },
        ficheViewsByDay: {
          '2026-12-22': {'fiches/Harcelement.md': 2}
        },
        quizRuns: {'harcelement': 2},
        quizScoreSum: {'harcelement': 5},
        quizMaxSum: {'harcelement': 6},
        ttsPlays: 3,
        emergencyOpens: 1,
        trackingSince: '2026-12-01',
      );
      expect(s.appOpensForMonth(now), 7);
      expect(s.appOpensForDay(now), 3);
      expect(s.totalFicheViews, 6);
      expect(s.ficheViewsTotalForMonth(now), 3);
      expect(s.ficheViewsTotalForDay(now), 2);
      expect(s.totalQuizRuns, 2);
      expect(s.averagePercentFor('harcelement'), closeTo(83.33, 0.1));
      expect(s.averagePercentFor('missing'), isNull);
    });
  });
}
