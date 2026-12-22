import 'package:fiches_reflexes/fiche_sections.dart';
import 'package:fiches_reflexes/fiche_service.dart';
import 'package:fiches_reflexes/quiz_data.dart';
import 'package:fiches_reflexes/theme.dart';
import 'package:fiches_reflexes/tts_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('splitFicheIntoTabs', () {
    test('splits Harcelement into Essentiel, Victime, Témoin, Aide, and Quiz tabs', () {
      const md = '''
# 🛑 Harcèlement : Le silence protège les harceleurs

> La parole protège les victimes.

## ❓ Qu'est-ce que le harcèlement ?
Violence répétée.

## 🙋 Si tu es victime
- Ne pas culpabiliser

## 👀 Si tu es témoin
- Ne pas partager

## 🚨 En parler, c'est déjà agir !
| Contact | Rôle |
|---|---|
| 3018 | Harcèlement |
''';
      final tabs = splitFicheIntoTabs(const Fiche('fiches/Harcelement.md'), md);
      expect(tabs.map((t) => t.label).toList(), [
        'Essentiel',
        'Victime',
        'Témoin',
        'Aide',
        'Quiz',
      ]);
      expect(tabs.last.isQuiz, isTrue);
      expect(tabs.last.quiz?.id, 'harcelement');
    });

    test('splits Addictions into Essentiel, Agir, Aide, and Quiz tabs', () {
      const md = '''
# 🚭 Addictions : Protéger sa santé

## ❓ Qu'est-ce qu'une addiction ?
Dépendance.

## ✅ Les bons réflexes
- S'informer

## 🚨 Où trouver de l'aide ?
CSAPA Nîmes
''';
      final tabs = splitFicheIntoTabs(const Fiche('fiches/Addictions.md'), md);
      expect(tabs.map((t) => t.label).toList(), [
        'Essentiel',
        'Agir',
        'Aide',
        'Quiz',
      ]);
    });
  });

  group('quiz_data', () {
    test('all 5 quizzes have 3 valid questions', () {
      expect(ficheQuizzes.length, 5);
      for (final q in ficheQuizzes) {
        expect(q.questions.length, 3);
        for (final item in q.questions) {
          expect(item.correctIndex, greaterThanOrEqualTo(0));
          expect(item.correctIndex, lessThan(item.options.length));
        }
      }
    });

    test('quizForFiche matches each topic', () {
      expect(quizForFiche(const Fiche('fiches/Addictions.md'))?.id, 'addictions');
      expect(quizForFiche(const Fiche('fiches/Discriminations.md'))?.id, 'discriminations');
      expect(quizForFiche(const Fiche('fiches/Harcelement.md'))?.id, 'harcelement');
      expect(quizForFiche(const Fiche('fiches/Les-Violences.md'))?.id, 'violences');
      expect(quizForFiche(const Fiche('fiches/Prostitution.md'))?.id, 'prostitution');
    });
  });

  group('markdownToSpeechText', () {
    test('strips links, emojis, video lines, and markdown markup', () {
      const md = '''
# 🛑 Harcèlement
[▶️ Visionner la vidéo](videos/harcelement.mp4)
Appelez le [**3018**](tel:3018)<br>Gratuit
| A | B |
|---|---|
| Un | Deux |
''';
      final speech = markdownToSpeechText(md);
      expect(speech, isNot(contains('videos/harcelement.mp4')));
      expect(speech, isNot(contains('tel:3018')));
      expect(speech, isNot(contains('<br>')));
      expect(speech, isNot(contains('---')));
      expect(speech, contains('Harcèlement'));
      expect(speech, contains('3018'));
      expect(speech, contains('Gratuit'));
    });
  });

  group('ClicPalette', () {
    test('supports light (B), dark (D), winter, and high-contrast palettes', () {
      final light = ClicPalette.of(style: AppThemeStyle.light, winter: false, highContrast: false);
      final dark = ClicPalette.of(style: AppThemeStyle.dark, winter: false, highContrast: false);
      final winter = ClicPalette.of(style: AppThemeStyle.dark, winter: true, highContrast: false);
      final hc = ClicPalette.of(style: AppThemeStyle.light, winter: true, highContrast: true);
      expect(light.isDark, isFalse);
      expect(dark.isDark, isTrue);
      expect(winter.winter, isTrue);
      expect(hc.highContrast, isTrue);
      expect(hc.winter, isFalse);
    });
  });
}
