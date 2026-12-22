import 'package:fiches_reflexes/fiche_service.dart';
import 'package:fiches_reflexes/pages/home_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('extractTitleFromMarkdown', () {
    test('strips emoji and subtitle after colon', () {
      expect(
        extractTitleFromMarkdown('# 🛑 Harcèlement : Le silence protège les harceleurs'),
        'Harcèlement',
      );
      expect(
        extractTitleFromMarkdown('# 🚭 Addictions : Protéger sa santé'),
        'Addictions',
      );
      expect(
        extractTitleFromMarkdown('# 🛑 Les Violences : Savoir les reconnaître'),
        'Les Violences',
      );
    });

    test('returns null when no H1 exists', () {
      expect(extractTitleFromMarkdown('## Sous-titre\nTexte'), isNull);
    });
  });

  group('extractVideoUrls', () {
    test('resolves relative and absolute video links', () {
      const fiche = Fiche('fiches/Addictions.md');
      const md = '''
[Vidéo 1](videos/addictions.mp4)
[Vidéo 2](https://example.org/demo.webm)
[Site](https://example.org/page)
''';
      expect(extractVideoUrls(fiche, md), [
        'https://raw.githubusercontent.com/ntc30/fiches-reflexes-app/main/fiches/videos/addictions.mp4',
        'https://example.org/demo.webm',
      ]);
    });
  });

  group('naturalCompare', () {
    test('compares accents and numbers naturally', () {
      expect(naturalCompare('Fiche 2', 'Fiche 10'), lessThan(0));
      expect(naturalCompare('Égalité', 'egalite'), 0);
    });
  });

  group('extractPreviewSnippets', () {
    test('extracts quote and concise highlights without markdown syntax', () {
      const md = '''
# 🛑 Harcèlement
> 💡 **La parole protège les victimes.**
- ✅ **Conserver les preuves** avant tout
- ✅ **Bloquer et signaler** les auteurs sur les réseaux
''';
      final snippets = extractPreviewSnippets(md);
      expect(snippets.length, 3);
      expect(snippets.first, contains('La parole protège les victimes'));
      expect(snippets.first, isNot(contains('**')));
    });
  });

  group('pickDaily', () {
    test('is deterministic for a given date', () {
      const all = [
        Fiche('fiches/Addictions.md'),
        Fiche('fiches/Harcelement.md'),
        Fiche('fiches/Prostitution.md'),
      ];
      final d = DateTime(2026, 12, 22);
      expect(pickDaily(all, now: d).path, pickDaily(all, now: d).path);
    });
  });
}
