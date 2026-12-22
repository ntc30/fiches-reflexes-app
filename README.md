# Clic30 — Fiches Réflexes

Application Flutter **Clic30** (*Prévention jeunesse • Gendarmerie nationale • MPF30*).

## Nouveautés v1.3

- **Thèmes Clair (B) & Sombre (D)** : bascule rapide depuis le bouton **Thème** de la barre du bas.
- **Thème Hiver ❄️** : teinte givrée et légères chutes de neige désactivables à tout moment (activé automatiquement en décembre–février si non personnalisé).
- **Onglets intelligents dans les fiches** : découpage automatique (`Essentiel`, `Victime`, `Témoin`, `Agir`, `Aide`, `Quiz`).
- **Quiz réflexes** : 5 quiz de 3 questions (1 par fiche) + *Quiz réflexe du jour*.
- **Mode lecture vocale (TTS)** : bouton *Écouter la fiche* en français (`fr-FR`) qui lit l'onglet affiché.

## Structure du projet

- `lib/main.dart` : point d'entrée de l'application
- `lib/theme.dart` : palettes Clair (B), Sombre (D), Hiver et Contraste élevé
- `lib/prefs.dart` : préférences persistées (favoris, thème, hiver, contraste, taille de texte)
- `lib/pages/` : écrans principaux (`home_page.dart`, `fiche_page.dart`, `quiz_hub_page.dart`)
- `lib/widgets/` : composants UI (`app_background.dart`, `bottom_nav_bar.dart`, `fiche_card.dart`, `video_box.dart`, `emergency_sheet.dart`, `theme_sheet.dart`, `snow_overlay.dart`, `quiz_view.dart`, `markdown_br.dart`)
- `lib/fiche_service.dart` : chargement des fiches depuis GitHub, cache SHA hors-ligne et extraction des titres/vidéos
- `lib/fiche_sections.dart` : découpage Markdown en onglets thématiques
- `lib/quiz_data.dart` : quiz de prévention par thématique
- `lib/tts_service.dart` : synthèse vocale française et nettoyage Markdown
- `lib/phone_links.dart` : liens `tel:` et `mailto:` automatiques
- `lib/emergency_numbers.dart` : annuaire des numéros d'urgence et d'aide en 1 tap
- `fiches/` : fiches Markdown (`.md`), vidéos (`fiches/videos/`) et miniatures optionnelles (`fiches/images/`)
- `pwa/` : ressources PWA, icône source (`Clic30.png`) et configurations `flutter_launcher_icons`

## Développement local

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
