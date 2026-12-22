import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../admin/ai_prompt_builder.dart';
import '../admin/github_admin_service.dart';
import '../fiche_sections.dart';
import '../fiche_service.dart';
import '../quiz_data.dart';
import '../theme.dart';

class AdminEditTab extends StatefulWidget {
  final List<Fiche> fiches;
  final ClicPalette palette;
  const AdminEditTab({
    super.key,
    required this.fiches,
    required this.palette,
  });

  @override
  State<AdminEditTab> createState() => _AdminEditTabState();
}

class _AdminEditTabState extends State<AdminEditTab> {
  Fiche? _selected;
  FicheQuiz? _linkedQuiz;
  bool _loading = false;
  bool _saving = false;
  String? _error;

  final _markdownCtrl = TextEditingController();
  final _quizJsonCtrl = TextEditingController();
  final _changeReqCtrl = TextEditingController();
  final _aiResponseCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.fiches.isNotEmpty) {
      _selectFiche(widget.fiches.first);
    }
  }

  @override
  void dispose() {
    _markdownCtrl.dispose();
    _quizJsonCtrl.dispose();
    _changeReqCtrl.dispose();
    _aiResponseCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectFiche(Fiche fiche) async {
    setState(() {
      _selected = fiche;
      _loading = true;
      _error = null;
      _aiResponseCtrl.clear();
    });
    try {
      final md = await FicheService.loadContent(fiche, forceRefresh: true);
      final q = quizForFiche(fiche);
      if (!mounted) return;
      setState(() {
        _markdownCtrl.text = md;
        _linkedQuiz = q;
        _quizJsonCtrl.text = q == null
            ? ''
            : const JsonEncoder.withIndent('  ').convert(q.toJson());
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger la fiche : $e';
        _loading = false;
      });
    }
  }

  Future<void> _copyModifyPrompt() async {
    final fiche = _selected;
    if (fiche == null) return;
    if (_changeReqCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Décrivez d’abord la modification souhaitée.'),
        ),
      );
      return;
    }
    final prompt = buildAiModifyPrompt(
      existingSlug: fiche.stem,
      existingTitle: fiche.title,
      existingMarkdown: _markdownCtrl.text,
      existingQuiz: _linkedQuiz,
      changeRequest: _changeReqCtrl.text,
    );
    await Clipboard.setData(ClipboardData(text: prompt));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Prompt de modification copié ! Collez-le dans votre IA.'),
      ),
    );
  }

  void _applyAiJson() {
    try {
      final payload = parseAiFicheJson(_aiResponseCtrl.text);
      setState(() {
        _markdownCtrl.text = payload.markdown;
        _linkedQuiz = payload.quiz;
        _quizJsonCtrl.text =
            const JsonEncoder.withIndent('  ').convert(payload.quiz.toJson());
        _error = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Modifications IA appliquées dans l’éditeur. Vérifiez puis enregistrez.'),
        ),
      );
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('FormatException: ', ''));
    }
  }

  Future<void> _save() async {
    final fiche = _selected;
    if (fiche == null) return;
    if (_markdownCtrl.text.trim().length < 20) {
      setState(() => _error = 'Le contenu Markdown est trop court.');
      return;
    }

    FicheQuiz? quizToSave;
    final rawQuiz = _quizJsonCtrl.text.trim();
    if (rawQuiz.isNotEmpty) {
      try {
        quizToSave = FicheQuiz.fromJson(
          jsonDecode(rawQuiz) as Map<String, dynamic>,
        );
      } catch (e) {
        setState(() => _error = 'JSON du quiz invalide : $e');
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await GitHubAdminService.updateExistingFiche(
        fiche: fiche,
        markdown: _markdownCtrl.text,
        quiz: quizToSave,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fiche « ${fiche.title} » mise à jour sur GitHub !')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final fiche = _selected;
    if (fiche == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cette fiche ?'),
        content: Text(
          'La fiche « ${fiche.title} » (${fiche.path}) sera retirée du dépôt GitHub.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _saving = true);
    try {
      await GitHubAdminService.deleteFiche(fiche);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fiche « ${fiche.title} » supprimée.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    if (widget.fiches.isEmpty) {
      return Center(
        child: Text('Aucune fiche disponible.', style: TextStyle(color: p.muted)),
      );
    }
    final tabsPreview = _selected == null
        ? const <FicheSectionTab>[]
        : splitFicheIntoTabs(_selected!, _markdownCtrl.text);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Picker + AI assistant
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Choisir la fiche à modifier',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _selected?.path,
                      decoration: const InputDecoration(
                        labelText: 'Fiche existante',
                        border: OutlineInputBorder(),
                      ),
                      items: widget.fiches
                          .map(
                            (f) => DropdownMenuItem(
                              value: f.path,
                              child: Text(f.title),
                            ),
                          )
                          .toList(),
                      onChanged: (path) {
                        final target =
                            widget.fiches.where((f) => f.path == path).firstOrNull;
                        if (target != null) _selectFiche(target);
                      },
                    ),
                    if (_loading) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      'Option rapide : demander la modification à votre IA',
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _changeReqCtrl,
                      maxLines: 2,
                      style: TextStyle(color: p.text, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Décrivez la demande (ex: ajoute le numéro 3020...)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _loading ? null : _copyModifyPrompt,
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Générer & copier le prompt IA'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _aiResponseCtrl,
                      maxLines: 3,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 11.5,
                        fontFamily: 'monospace',
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Coller la réponse JSON de l’IA (optionnel)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _aiResponseCtrl.text.trim().isEmpty && _loading
                          ? null
                          : _applyAiJson,
                      icon: const Icon(Icons.download_done),
                      label: const Text('Appliquer le JSON IA dans l’éditeur'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Direct editor
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Édition directe',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Onglets détectés : ${tabsPreview.map((t) => t.label).join(' • ')}',
                      style: TextStyle(color: p.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _markdownCtrl,
                      maxLines: 14,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(
                        color: p.text,
                        fontSize: 12.5,
                        fontFamily: 'monospace',
                        height: 1.4,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Contenu Markdown de la fiche',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _quizJsonCtrl,
                      maxLines: 8,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 11.5,
                        fontFamily: 'monospace',
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Quiz associé (JSON, optionnel)',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Color(0xFFEF4444),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: _saving ? null : _confirmDelete,
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Color(0xFFEF4444),
                          ),
                          label: const Text(
                            'Supprimer',
                            style: TextStyle(color: Color(0xFFEF4444)),
                          ),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: p.accent,
                            foregroundColor: p.onAccent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 13,
                            ),
                          ),
                          onPressed: _saving || _loading ? null : _save,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.save),
                          label: Text(
                            _saving
                                ? 'Enregistrement…'
                                : 'Enregistrer sur GitHub',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
