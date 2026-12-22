# Clic30 — Fiches Réflexes

Application Flutter **Clic30** (*Prévention jeunesse • Gendarmerie nationale • MPF30*).

## Nouveautés v1.4

- **Fiche ou Information « À la une »** : bandeau piloté par `data/featured.json` (fiche existante ou message d'information/lien externe).
- **Espace Administration équipe MPF30 (caché & sécurisé)** :
  - **Accès discret** : **appui long sur le titre `Clic30`** ou sur le **numéro de version** en bas de l'accueil.
  - **Sécurité** : aucun mot de passe stocké dans le dépôt public. Connexion via un **GitHub Fine-grained PAT** limité à `ntc30/fiches-reflexes-app` (*Contents : Read and write*). Session en mémoire par défaut (case *Mémoriser sur cet appareil* décochée).
  - **Onglet « À la une »** : choisir la fiche mise en avant ou publier un message d'information.
  - **Onglet « Stats »** : téléchargements APK réels (GitHub Releases) + statistiques de consultation anonymes conformes RGPD (vues par fiche, quiz, TTS, urgences) avec export JSON.
  - **Onglet « Ajouter » (ODT + Prompt IA + JSON)** :
    1. Import d'un fichier `.odt` / `.txt` / `.md` (extraction côté client) + nom de la vidéo `.mp4` (upload direct possible ≤ 20 Mo).
    2. Génération et copie automatique du prompt IA basé sur le modèle [`data/ai_fiche_schema.json`](data/ai_fiche_schema.json).
    3. Import/collage de la réponse JSON de votre IA personnelle, validation stricte et prévisualisation des onglets + quiz.
    4. Publication en 1 clic sur GitHub (`fiches/<Slug>.md` + `data/quizzes/<id>.json` chargés dynamiquement sans recompiler l'application).

## Nouveautés v1.3

- **Thèmes Clair (B) & Sombre (D)** + **Thème Hiver ❄️** (chutes de neige légères désactivables).
- **Barre de navigation basse** (*Accueil*, *Quiz*, *Urgences*, bouton *Thème* dynamique).
- **5 quiz réflexes** (3 questions par fiche) + *Quiz réflexe du jour*.
- **Onglets intelligents** dans les fiches (`Essentiel`, `Victime`, `Témoin`, `Agir`, `Aide`, `Quiz`).
- **Lecture vocale (TTS)** en français (`flutter_tts`).

## Développement local

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run
```
