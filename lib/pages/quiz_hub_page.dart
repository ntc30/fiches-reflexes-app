import 'package:flutter/material.dart';
import '../prefs.dart';
import '../quiz_data.dart';
import '../widgets/app_background.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/fiche_card.dart';
import '../widgets/quiz_view.dart';

class QuizHubPage extends StatelessWidget {
  const QuizHubPage({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Prefs.revision,
        builder: (context, _, __) {
          final p = Prefs.palette;
          final daily = pickDailyQuiz();
          return Scaffold(
            appBar: AppBar(
              backgroundColor: p.appBarBg,
              foregroundColor: p.appBarFg,
              title: const Text(
                'Quiz réflexes',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            bottomNavigationBar: ClicBottomNavBar(
              palette: p,
              activeIndex: 1,
              onHome: () => Navigator.of(context).popUntil((r) => r.isFirst),
              onQuiz: () {},
            ),
            body: AppBackground(
              palette: p,
              watermark: Icons.quiz,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      FlashTile(
                        palette: p,
                        radius: 20,
                        borderColor: p.accent,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => QuizPlayerPage(quiz: daily),
                          ),
                        ),
                        builder: (fg, accent) => ListTile(
                          leading: CircleAvatar(
                            backgroundColor: accent.withValues(alpha: 0.18),
                            foregroundColor: accent,
                            child: const Icon(Icons.bolt),
                          ),
                          title: Text(
                            'Quiz réflexe du jour',
                            style: TextStyle(
                              color: fg,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            '${daily.title} • ${daily.questions.length} questions',
                            style: TextStyle(color: p.muted),
                          ),
                          trailing: Icon(Icons.play_arrow, color: accent),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 10),
                        child: Text(
                          'Tous les thèmes',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      ...ficheQuizzes.map((q) {
                        final visual = visualForFicheKey(q.keyword);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: FlashTile(
                            palette: p,
                            radius: 18,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => QuizPlayerPage(quiz: q),
                              ),
                            ),
                            builder: (fg, accent) => ListTile(
                              leading: CircleAvatar(
                                backgroundColor: p.isDark
                                    ? visual.darkColors.first
                                    : visual.lightColors.first,
                                foregroundColor: p.isDark
                                    ? Colors.white
                                    : visual.lightIconColor,
                                child: Icon(visual.icon, size: 22),
                              ),
                              title: Text(
                                q.title,
                                style: TextStyle(
                                  color: fg,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${q.questions.length} questions • ~1 min',
                                style: TextStyle(color: p.muted, fontSize: 12),
                              ),
                              trailing: Icon(Icons.chevron_right, color: accent),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
}

class QuizPlayerPage extends StatelessWidget {
  final FicheQuiz quiz;
  const QuizPlayerPage({super.key, required this.quiz});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Prefs.revision,
        builder: (context, _, __) {
          final p = Prefs.palette;
          return Scaffold(
            appBar: AppBar(
              backgroundColor: p.appBarBg,
              foregroundColor: p.appBarFg,
              title: Text('Quiz — ${quiz.title}'),
            ),
            body: AppBackground(
              palette: p,
              child: QuizView(quiz: quiz, palette: p),
            ),
          );
        },
      );
}
