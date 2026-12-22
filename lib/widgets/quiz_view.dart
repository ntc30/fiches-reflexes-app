import 'package:flutter/material.dart';
import '../quiz_data.dart';
import '../stats_service.dart';
import '../theme.dart';
import 'emergency_sheet.dart';

class QuizView extends StatefulWidget {
  final FicheQuiz quiz;
  final ClicPalette palette;
  final VoidCallback? onCompleted;

  const QuizView({
    super.key,
    required this.quiz,
    required this.palette,
    this.onCompleted,
  });

  @override
  State<QuizView> createState() => _QuizViewState();
}

class _QuizViewState extends State<QuizView> {
  int _index = 0;
  int _score = 0;
  int? _selected;
  bool _finished = false;

  void _choose(int i) {
    if (_selected != null) return;
    final correct = i == widget.quiz.questions[_index].correctIndex;
    setState(() {
      _selected = i;
      if (correct) _score++;
    });
  }

  void _next() {
    if (_index + 1 >= widget.quiz.questions.length) {
      setState(() => _finished = true);
      StatsService.recordQuizCompletion(
        quizId: widget.quiz.id,
        score: _score,
        total: widget.quiz.questions.length,
      );
      widget.onCompleted?.call();
      return;
    }
    setState(() {
      _index++;
      _selected = null;
    });
  }

  void _restart() {
    setState(() {
      _index = 0;
      _score = 0;
      _selected = null;
      _finished = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final total = widget.quiz.questions.length;

    if (_finished) {
      final perfect = _score == total;
      final good = _score >= (total * 2 / 3).ceil();
      final badgeColor = perfect
          ? const Color(0xFF10B981)
          : (good ? p.accent : const Color(0xFFF59E0B));
      final message = perfect
          ? 'Bravo ! Tu connais parfaitement les bons réflexes.'
          : (good
              ? 'Très bien ! Tu as les principaux réflexes en tête.'
              : 'Bon entraînement ! Relis la fiche pour ne rien oublier.');

      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: p.border, width: p.highContrast ? 2 : 1),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: badgeColor.withValues(alpha: 0.18),
                    foregroundColor: badgeColor,
                    child: Icon(
                      perfect ? Icons.emoji_events : Icons.check_circle,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Score : $_score / $total',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.muted, fontSize: 15, height: 1.4),
                  ),
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                        onPressed: _restart,
                        icon: const Icon(Icons.replay),
                        label: const Text('Rejouer'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.text,
                          side: BorderSide(color: p.border),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                        ),
                        onPressed: () => showEmergencySheet(context, palette: p),
                        icon: const Icon(Icons.emergency, color: Color(0xFFFF5252)),
                        label: const Text('Numéros d’aide'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final q = widget.quiz.questions[_index];
    final answered = _selected != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${_index + 1} / $total',
                    style: TextStyle(
                      color: p.accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    'Score : $_score',
                    style: TextStyle(
                      color: p.muted,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (_index + (answered ? 1 : 0)) / total,
                  backgroundColor: p.surfaceAlt,
                  color: p.accent,
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: p.border,
                    width: p.highContrast ? 2 : 1,
                  ),
                ),
                child: Text(
                  q.question,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ...List.generate(q.options.length, (i) {
                final isCorrect = i == q.correctIndex;
                final isChosen = i == _selected;
                Color bg = p.surface;
                Color borderColor = p.border;
                IconData? trailing;
                Color? trailingColor;

                if (answered) {
                  if (isCorrect) {
                    bg = const Color(0xFF10B981).withValues(alpha: p.isDark ? 0.22 : 0.14);
                    borderColor = const Color(0xFF10B981);
                    trailing = Icons.check_circle;
                    trailingColor = const Color(0xFF10B981);
                  } else if (isChosen) {
                    bg = const Color(0xFFEF4444).withValues(alpha: p.isDark ? 0.22 : 0.14);
                    borderColor = const Color(0xFFEF4444);
                    trailing = Icons.cancel;
                    trailingColor = const Color(0xFFEF4444);
                  }
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: bg,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: answered ? null : () => _choose(i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: borderColor,
                            width: (answered && (isCorrect || isChosen)) ? 2 : 1,
                          ),
                        ),
                        child: Row(children: [
                          Expanded(
                            child: Text(
                              q.options[i],
                              style: TextStyle(
                                color: p.text,
                                fontSize: 15,
                                fontWeight: (answered && isCorrect)
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (trailing != null) ...[
                            const SizedBox(width: 8),
                            Icon(trailing, color: trailingColor, size: 22),
                          ],
                        ]),
                      ),
                    ),
                  ),
                );
              }),
              if (answered) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                    border: Border(
                      left: BorderSide(
                        color: _selected == q.correctIndex
                            ? const Color(0xFF10B981)
                            : const Color(0xFFF59E0B),
                        width: 4,
                      ),
                    ),
                  ),
                  child: Text(
                    q.explanation,
                    style: TextStyle(color: p.text, fontSize: 14, height: 1.4),
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.onAccent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed: _next,
                    icon: Icon(
                      _index + 1 >= total ? Icons.flag : Icons.arrow_forward,
                    ),
                    label: Text(
                      _index + 1 >= total ? 'Voir mon score' : 'Question suivante',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
