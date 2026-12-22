# Clic30 — Fiches Réflexes

Application Flutter **Clic30** (*Prévention jeunesse • Gendarmerie nationale • MPF30*).

## Structure du projet

- `lib/main.dart` : point d'entrée de l'application
- `lib/pages/` : écrans principaux (`home_page.dart`, `fiche_page.dart`)
- `lib/widgets/` : composants UI (`app_background.dart`, `fiche_card.dart`, `video_box.dart`, `emergency_sheet.dart`)
- `lib/fiche_service.dart` : chargement des fiches depuis GitHub, cache SHA hors-ligne et extraction des titres/vidéos
- `lib/phone_links.dart` : transformation automatique des numéros de téléphone et adresses e-mail en liens cliquables
- `lib/emergency_numbers.dart` : annuaire des numéros d'urgence et d'aide accessibles en un geste
- `fiches/` : fiches au format Markdown (`.md`), vidéos (`fiches/videos/`) et miniatures optionnelles (`fiches/images/`)
- `pwa/` : ressources PWA, icônes source (`Clic30.png`) et configurations `flutter_launcher_icons`

## Ajouter ou modifier une fiche

1. Ajoutez ou modifiez un fichier `.md` dans `fiches/`.
   - La première ligne `# Titre` est utilisée automatiquement comme titre affiché (sans emoji ni sous-titre après `:`).
   - Les liens vers des vidéos `.mp4` (ex. `[Visionner](videos/ma-fiche.mp4)`) sont convertis en lecteurs intégrés.
   - Optionnel : placez une miniature du même nom dans `fiches/images/` (`.webp`, `.jpg`, `.jpeg` ou `.png`).
2. Les numéros français (`0X...`, `+33...`, `15/17/18` contextualisés, `112/114/115/116/119`, `3018/3020/3114/3919/3928`) et les e-mails sont automatiquement cliquables.
3. Les push sur `main` déclenchent automatiquement :
   - **Build APK** (release GitHub `build-<numéro>`)
   - **Deploy Web Preview** (GitHub Pages)

## Développement local

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
