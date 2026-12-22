import 'package:flutter/material.dart';
import '../fiche_service.dart';
import '../quiz_data.dart';

class FicheSectionTab {
  final String label;
  final String markdown;
  final bool isQuiz;
  final FicheQuiz? quiz;

  const FicheSectionTab({
    required this.label,
    this.markdown = '',
    this.isQuiz = false,
    this.quiz,
  });
}

/// Splits a Markdown fiche into user-friendly tabs based on `## ` headings.
/// Automatically detects `Victime` / `Témoin` sections (e.g. Harcèlement) and
/// falls back to `Essentiel` / `Agir` / `Aide` for general prevention fiches.
List<FicheSectionTab> splitFicheIntoTabs(Fiche fiche, String md) {
  final lines = md.split('\n');
  final intro = <String>[];
  final sections = <({String heading, List<String> lines})>[];

  String? currentHeading;
  var currentLines = <String>[];
  var inFence = false;

  for (final line in lines) {
    if (line.trimLeft().startsWith('```')) {
      inFence = !inFence;
    }
    if (!inFence && line.startsWith('## ')) {
      if (currentHeading != null) {
        sections.add((heading: currentHeading, lines: currentLines));
      }
      currentHeading = line.substring(3).trim();
      currentLines = [line];
    } else if (currentHeading == null) {
      intro.add(line);
    } else {
      currentLines.add(line);
    }
  }
  if (currentHeading != null) {
    sections.add((heading: currentHeading, lines: currentLines));
  }

  String cleanHeading(String h) => foldText(h);

  final essentiel = <String>[...intro];
  final victime = <String>[];
  final temoin = <String>[];
  final agir = <String>[];
  final aide = <String>[];

  var hasSplitVictimWitness = false;
  for (final s in sections) {
    final k = cleanHeading(s.heading);
    if (k.contains('si tu es victime')) {
      hasSplitVictimWitness = true;
      break;
    }
  }

  for (final s in sections) {
    final k = cleanHeading(s.heading);
    if (hasSplitVictimWitness && k.contains('victime') && !k.contains('temoin')) {
      victime.addAll(s.lines);
    } else if (hasSplitVictimWitness && k.contains('temoin')) {
      temoin.addAll(s.lines);
    } else if (k.contains('ou trouver') ||
        k.contains('en parler') ||
        k.contains('aide') ||
        k.contains('contact') ||
        k.contains('ressource') ||
        k.contains('urgence')) {
      aide.addAll(s.lines);
    } else if (k.contains('bon reflexe') ||
        k.contains('reflexes') ||
        k.contains('signe') ||
        k.contains('piege') ||
        k.contains('victime') ||
        k.contains('temoin') ||
        k.contains('que faire') ||
        k.contains('messages essentiels')) {
      agir.addAll(s.lines);
    } else if (s.lines.length <= 3 && aide.isNotEmpty) {
      // Short closing slogan banner after Help section
      aide.addAll(s.lines);
    } else {
      essentiel.addAll(s.lines);
    }
  }

  final tabs = <FicheSectionTab>[];
  void addIfNotEmpty(String label, List<String> chunk) {
    final text = chunk.join('\n').trim();
    if (text.isNotEmpty) {
      tabs.add(FicheSectionTab(label: label, markdown: text));
    }
  }

  addIfNotEmpty('Essentiel', essentiel);
  if (hasSplitVictimWitness) {
    addIfNotEmpty('Victime', victime);
    addIfNotEmpty('Témoin', temoin);
  }
  addIfNotEmpty('Agir', agir);
  addIfNotEmpty('Aide', aide);

  final quiz = quizForFiche(fiche);
  if (quiz != null) {
    tabs.add(FicheSectionTab(label: 'Quiz', isQuiz: true, quiz: quiz));
  }

  if (tabs.isEmpty) {
    tabs.add(FicheSectionTab(label: 'Fiche', markdown: md));
  }
  return tabs;
}

IconData iconForFicheTab(String label) {
  switch (foldText(label)) {
    case 'victime':
      return Icons.person_outline;
    case 'temoin':
      return Icons.visibility_outlined;
    case 'agir':
      return Icons.check_circle_outline;
    case 'aide':
      return Icons.support_agent;
    case 'quiz':
      return Icons.quiz_outlined;
    default:
      return Icons.menu_book_outlined;
  }
}
