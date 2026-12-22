import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../admin/ai_prompt_builder.dart';
import '../admin/github_admin_service.dart';
import '../admin/odt_extractor.dart';
import '../featured_service.dart';
import '../fiche_sections.dart';
import '../fiche_service.dart';
import '../prefs.dart';
import '../stats_service.dart';
import '../theme.dart';
import '../widgets/admin_edit_tab.dart';
import '../widgets/app_background.dart';

class AdminPage extends StatefulWidget {
  final List<Fiche> fiches;
  const AdminPage({super.key, required this.fiches});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  bool _checkingSession = true;
  bool _authenticated = GitHubAdminService.isAuthenticated;

  // Login controllers
  final _tokenCtrl = TextEditingController();
  bool _rememberToken = false;
  bool _loggingIn = false;
  String? _loginError;

  @override
  void initState() {
    super.initState();
    _initSession();
  }

  Future<void> _initSession() async {
    final restored = await GitHubAdminService.tryRestoreSavedToken();
    if (!mounted) return;
    setState(() {
      _authenticated = restored;
      _checkingSession = false;
    });
  }

  @override
  void dispose() {
    _tokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _loggingIn = true;
      _loginError = null;
    });
    try {
      final ok = await GitHubAdminService.signIn(
        _tokenCtrl.text,
        rememberOnDevice: _rememberToken,
      );
      if (!mounted) return;
      if (ok) {
        _tokenCtrl.clear();
        setState(() => _authenticated = true);
      } else {
        setState(() => _loginError = 'Jeton vide ou invalide.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loginError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loggingIn = false);
    }
  }

  Future<void> _logout() async {
    await GitHubAdminService.signOut();
    if (!mounted) return;
    setState(() => _authenticated = false);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Prefs.revision,
        builder: (context, _, __) {
          final p = Prefs.palette;

          if (_checkingSession) {
            return Scaffold(
              appBar: AppBar(
                backgroundColor: p.appBarBg,
                foregroundColor: p.appBarFg,
                title: const Text('Administration MPF30'),
              ),
              body: AppBackground(
                palette: p,
                child: Center(child: CircularProgressIndicator(color: p.accent)),
              ),
            );
          }

          if (!_authenticated) {
            return Scaffold(
              appBar: AppBar(
                backgroundColor: p.appBarBg,
                foregroundColor: p.appBarFg,
                title: const Text('Espace équipe MPF30'),
              ),
              body: AppBackground(
                palette: p,
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              CircleAvatar(
                                backgroundColor: p.accent.withValues(alpha: 0.16),
                                foregroundColor: p.accent,
                                child: const Icon(Icons.admin_panel_settings),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Accès réservé à l’équipe',
                                  style: TextStyle(
                                    color: p.text,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ]),
                            const SizedBox(height: 12),
                            Text(
                              'Pour protéger le dépôt public, aucun mot de passe n’est stocké dans l’application. Connectez-vous avec un jeton GitHub personnel (Fine-grained PAT) limité au dépôt $owner/$repo avec le droit Contents : Read and write.',
                              style: TextStyle(
                                color: p.muted,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _tokenCtrl,
                              obscureText: true,
                              enableSuggestions: false,
                              autocorrect: false,
                              style: TextStyle(color: p.text),
                              decoration: InputDecoration(
                                labelText: 'Jeton GitHub (github_pat_...)',
                                prefixIcon: const Icon(Icons.key),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onSubmitted: (_) => _login(),
                            ),
                            const SizedBox(height: 8),
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              value: _rememberToken,
                              onChanged: (v) =>
                                  setState(() => _rememberToken = v ?? false),
                              title: Text(
                                'Mémoriser sur cet appareil uniquement',
                                style: TextStyle(color: p.text, fontSize: 13),
                              ),
                              subtitle: Text(
                                'Laissez décoché sur un ordinateur partagé.',
                                style: TextStyle(color: p.muted, fontSize: 11.5),
                              ),
                            ),
                            if (_loginError != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                _loginError!,
                                style: const TextStyle(
                                  color: Color(0xFFEF4444),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: p.accent,
                                foregroundColor: p.onAccent,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: _loggingIn ? null : _login,
                              icon: _loggingIn
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.lock_open),
                              label: Text(_loggingIn ? 'Vérification…' : 'Se connecter'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }

          return DefaultTabController(
            length: 4,
            child: Scaffold(
              appBar: AppBar(
                backgroundColor: p.appBarBg,
                foregroundColor: p.appBarFg,
                title: const Text(
                  'Admin Clic30',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                actions: [
                  IconButton(
                    tooltip: 'Déconnexion',
                    icon: const Icon(Icons.logout),
                    onPressed: _logout,
                  ),
                ],
                bottom: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.center,
                  labelColor: p.accent,
                  unselectedLabelColor: p.muted,
                  indicatorColor: p.accent,
                  tabs: const [
                    Tab(icon: Icon(Icons.campaign), text: 'À la une'),
                    Tab(icon: Icon(Icons.bar_chart), text: 'Stats'),
                    Tab(icon: Icon(Icons.edit_note), text: 'Modifier'),
                    Tab(icon: Icon(Icons.add_circle_outline), text: 'Ajouter'),
                  ],
                ),
              ),
              body: AppBackground(
                palette: p,
                child: TabBarView(
                  children: [
                    _FeaturedTab(fiches: widget.fiches, palette: p),
                    _StatsTab(fiches: widget.fiches, palette: p),
                    AdminEditTab(fiches: widget.fiches, palette: p),
                    _AddFicheTab(palette: p),
                  ],
                ),
              ),
            ),
          );
        },
      );
}

class _FeaturedTab extends StatefulWidget {
  final List<Fiche> fiches;
  final ClicPalette palette;
  const _FeaturedTab({required this.fiches, required this.palette});

  @override
  State<_FeaturedTab> createState() => _FeaturedTabState();
}

class _FeaturedTabState extends State<_FeaturedTab> {
  bool _loading = true;
  bool _saving = false;
  bool _enabled = true;
  FeaturedType _type = FeaturedType.fiche;
  String? _selectedPath;
  final _badgeCtrl = TextEditingController(text: 'À LA UNE');
  final _titleCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _btnCtrl = TextEditingController(text: 'En savoir plus');

  @override
  void initState() {
    super.initState();
    _loadCurrent();
  }

  Future<void> _loadCurrent() async {
    final item = await FeaturedService.load(forceRefresh: true);
    if (!mounted) return;
    setState(() {
      if (item != null) {
        _enabled = item.enabled;
        _type = item.type;
        _badgeCtrl.text = item.badge;
        _selectedPath = item.fichePath;
        _titleCtrl.text = item.title;
        _noteCtrl.text = item.note;
        _urlCtrl.text = item.url ?? '';
        _btnCtrl.text = item.buttonLabel ?? 'En savoir plus';
      } else if (widget.fiches.isNotEmpty) {
        _selectedPath = widget.fiches.first.path;
      }
      _loading = false;
    });
  }

  @override
  void dispose() {
    _badgeCtrl.dispose();
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    _urlCtrl.dispose();
    _btnCtrl.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    setState(() => _saving = true);
    try {
      final item = FeaturedItem(
        type: _type,
        enabled: _enabled,
        badge: _badgeCtrl.text.trim().isEmpty
            ? (_type == FeaturedType.info ? 'INFO' : 'À LA UNE')
            : _badgeCtrl.text.trim(),
        fichePath: _type == FeaturedType.fiche ? _selectedPath : null,
        title: _titleCtrl.text.trim().isNotEmpty
            ? _titleCtrl.text.trim()
            : (widget.fiches
                    .where((f) => f.path == _selectedPath)
                    .map((f) => f.title)
                    .firstOrNull ??
                'Information'),
        note: _noteCtrl.text.trim(),
        url: _type == FeaturedType.info ? _urlCtrl.text.trim() : null,
        buttonLabel: _type == FeaturedType.info ? _btnCtrl.text.trim() : null,
      );
      await GitHubAdminService.publishFeatured(item);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mise en avant publiée sur GitHub !')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : ${e.toString().replaceFirst("Exception: ", "")}')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: p.accent));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: p.accent,
                  title: Text(
                    'Afficher la carte « À la une » sur l’accueil',
                    style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Remplace « Fiche du jour » (une fiche ou une info).',
                    style: TextStyle(color: p.muted, fontSize: 12),
                  ),
                  value: _enabled,
                  onChanged: (v) => setState(() => _enabled = v),
                ),
                const SizedBox(height: 10),
                SegmentedButton<FeaturedType>(
                  segments: const [
                    ButtonSegment(
                      value: FeaturedType.fiche,
                      icon: Icon(Icons.description),
                      label: Text('Mettre une fiche'),
                    ),
                    ButtonSegment(
                      value: FeaturedType.info,
                      icon: Icon(Icons.campaign),
                      label: Text('Message / Info'),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (s) => setState(() => _type = s.first),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _badgeCtrl,
                  style: TextStyle(color: p.text),
                  decoration: const InputDecoration(
                    labelText: 'Badge (ex: À LA UNE, INFO, ALERTE)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                if (_type == FeaturedType.fiche) ...[
                  DropdownButtonFormField<String>(
                    initialValue: widget.fiches.any((f) => f.path == _selectedPath)
                        ? _selectedPath
                        : (widget.fiches.isNotEmpty ? widget.fiches.first.path : null),
                    decoration: const InputDecoration(
                      labelText: 'Fiche à mettre en avant',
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
                    onChanged: (v) {
                      setState(() {
                        _selectedPath = v;
                        final match = widget.fiches
                            .where((f) => f.path == v)
                            .firstOrNull;
                        if (match != null) {
                          _titleCtrl.text = match.title;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _titleCtrl,
                  style: TextStyle(color: p.text),
                  decoration: const InputDecoration(
                    labelText: 'Titre affiché',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _noteCtrl,
                  maxLines: 3,
                  style: TextStyle(color: p.text),
                  decoration: const InputDecoration(
                    labelText: 'Message court / accroche',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_type == FeaturedType.info) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _urlCtrl,
                    style: TextStyle(color: p.text),
                    decoration: const InputDecoration(
                      labelText: 'Lien externe optionnel (https://...)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _btnCtrl,
                    style: TextStyle(color: p.text),
                    decoration: const InputDecoration(
                      labelText: 'Libellé du bouton',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _saving ? null : _publish,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_upload),
                  label: Text(_saving ? 'Publication…' : 'Enregistrer sur GitHub'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsTab extends StatefulWidget {
  final List<Fiche> fiches;
  final ClicPalette palette;
  const _StatsTab({required this.fiches, required this.palette});

  @override
  State<_StatsTab> createState() => _StatsTabState();
}

enum _StatsPeriod { total, month, day }

class _StatsTabState extends State<_StatsTab> {
  _StatsPeriod _period = _StatsPeriod.total;
  late Future<AppStatsSnapshot> _localFuture = StatsService.loadLocal();
  late Future<int> _downloadsFuture =
      StatsService.loadTotalApkDownloads(token: GitHubAdminService.token);

  void _reload() {
    setState(() {
      _localFuture = StatsService.loadLocal();
      _downloadsFuture =
          StatsService.loadTotalApkDownloads(token: GitHubAdminService.token);
    });
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Réinitialiser les stats ?'),
        content: const Text(
          'Tous les compteurs locaux (vues, fiches consultées, quiz, TTS, urgences) seront remis à zéro.',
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
            child: const Text('Réinitialiser'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await StatsService.resetLocal();
      _reload();
    }
  }

  Widget _metricCard(ClicPalette p, IconData icon, String label, String value) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: Row(children: [
          Icon(icon, color: p.accent, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.muted, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final now = DateTime.now();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Global APK download counter (no build list)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border),
                ),
                child: Row(children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: p.accent.withValues(alpha: 0.16),
                    foregroundColor: p.accent,
                    child: const Icon(Icons.download, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Téléchargements APK (global)',
                          style: TextStyle(
                            color: p.muted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        FutureBuilder<int>(
                          future: _downloadsFuture,
                          builder: (_, s) {
                            if (s.connectionState != ConnectionState.done) {
                              return Text(
                                '…',
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                ),
                              );
                            }
                            return Text(
                              s.hasData ? '${s.data}' : 'Indisponible',
                              style: TextStyle(
                                color: p.text,
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Actualiser',
                    icon: Icon(Icons.refresh, color: p.accent),
                    onPressed: _reload,
                  ),
                ]),
              ),
              const SizedBox(height: 14),

              // Views: Total / Month / Day + Fiches breakdown + Reset
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border),
                ),
                child: FutureBuilder<AppStatsSnapshot>(
                  future: _localFuture,
                  builder: (_, s) {
                    if (!s.hasData) return const LinearProgressIndicator();
                    final st = s.data!;
                    final ficheMap = switch (_period) {
                      _StatsPeriod.total => st.ficheViews,
                      _StatsPeriod.month => st.ficheMapForMonth(now),
                      _StatsPeriod.day => st.ficheMapForDay(now),
                    };
                    final sortedViews = ficheMap.entries.toList()
                      ..sort((a, b) => b.value.compareTo(a.value));
                    final maxViews = sortedViews.isEmpty
                        ? 1
                        : sortedViews.first.value.clamp(1, 9999999);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Suivi des vues & consultations',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          st.trackingSince != null
                              ? 'Depuis le ${st.trackingSince} (compteurs locaux anonymes RGPD).'
                              : 'Compteurs locaux anonymes conformes RGPD.',
                          style: TextStyle(color: p.muted, fontSize: 12),
                        ),
                        const SizedBox(height: 12),

                        // App opens: Total / Month / Day
                        Text(
                          'Ouvertures de l’application',
                          style: TextStyle(
                            color: p.text,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.55,
                          children: [
                            _metricCard(p, Icons.public, 'Total', '${st.appOpensTotal}'),
                            _metricCard(p, Icons.calendar_month, 'Ce mois', '${st.appOpensForMonth(now)}'),
                            _metricCard(p, Icons.today, 'Aujourd’hui', '${st.appOpensForDay(now)}'),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Fiche views: Total / Month / Day
                        Text(
                          'Consultations de fiches',
                          style: TextStyle(
                            color: p.text,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.55,
                          children: [
                            _metricCard(p, Icons.menu_book, 'Total', '${st.totalFicheViews}'),
                            _metricCard(p, Icons.calendar_month, 'Ce mois', '${st.ficheViewsTotalForMonth(now)}'),
                            _metricCard(p, Icons.today, 'Aujourd’hui', '${st.ficheViewsTotalForDay(now)}'),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Usage summary
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.55,
                          children: [
                            _metricCard(p, Icons.quiz, 'Quiz', '${st.totalQuizRuns}'),
                            _metricCard(p, Icons.volume_up, 'Audio TTS', '${st.ttsPlays}'),
                            _metricCard(p, Icons.emergency, 'Urgences', '${st.emergencyOpens}'),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Period switcher for per-fiche breakdown
                        SegmentedButton<_StatsPeriod>(
                          segments: const [
                            ButtonSegment(value: _StatsPeriod.total, label: Text('Total')),
                            ButtonSegment(value: _StatsPeriod.month, label: Text('Ce mois')),
                            ButtonSegment(value: _StatsPeriod.day, label: Text('Aujourd’hui')),
                          ],
                          selected: {_period},
                          onSelectionChanged: (s) => setState(() => _period = s.first),
                        ),
                        const SizedBox(height: 12),

                        if (sortedViews.isEmpty)
                          Text(
                            'Aucune consultation enregistrée sur cette période.',
                            style: TextStyle(color: p.muted, fontSize: 13),
                          )
                        else
                          ...sortedViews.map((e) {
                            final title = widget.fiches
                                    .where((f) => f.path == e.key)
                                    .map((f) => f.title)
                                    .firstOrNull ??
                                e.key.split('/').last;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: TextStyle(
                                            color: p.text,
                                            fontSize: 13,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Text(
                                        '${e.value} vue${e.value > 1 ? 's' : ''}',
                                        style: TextStyle(
                                          color: p.accent,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: e.value / maxViews,
                                      minHeight: 7,
                                      backgroundColor: p.surfaceAlt,
                                      color: p.accent,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),

                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.surfaceAlt,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: p.border),
                          ),
                          child: Text(
                            'Astuce équipe : sans serveur externe, seul le total des téléchargements APK est global. Pour centraliser les vues de tous les téléphones (jour/mois/total + reset global), un compteur anonyme Cloudflare Worker ou Supabase peut être branché.',
                            style: TextStyle(color: p.muted, fontSize: 12, height: 1.35),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () async {
                                final jsonStr = const JsonEncoder.withIndent('  ')
                                    .convert(st.toJson());
                                await Clipboard.setData(
                                  ClipboardData(text: jsonStr),
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Export JSON copié !'),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.copy),
                              label: const Text('Copier export JSON'),
                            ),
                            FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                foregroundColor: const Color(0xFFEF4444),
                              ),
                              onPressed: _confirmReset,
                              icon: const Icon(Icons.restart_alt),
                              label: const Text('Réinitialiser les stats'),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddFicheTab extends StatefulWidget {
  final ClicPalette palette;
  const _AddFicheTab({required this.palette});

  @override
  State<_AddFicheTab> createState() => _AddFicheTabState();
}

class _AddFicheTabState extends State<_AddFicheTab> {
  final _titleCtrl = TextEditingController();
  final _videoNameCtrl = TextEditingController();
  final _rawTextCtrl = TextEditingController();
  final _promptCtrl = TextEditingController();
  final _aiJsonCtrl = TextEditingController();

  Uint8List? _videoBytes;
  String? _videoFileLabel;
  AiFichePayload? _parsed;
  String? _parseError;
  bool _publishing = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _videoNameCtrl.dispose();
    _rawTextCtrl.dispose();
    _promptCtrl.dispose();
    _aiJsonCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDocument() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['odt', 'txt', 'md'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final extracted = extractTextFromDocument(
        filename: file.name,
        bytes: bytes,
      );
      setState(() {
        _rawTextCtrl.text = extracted;
        if (_titleCtrl.text.trim().isEmpty) {
          _titleCtrl.text = file.name
              .replaceAll(RegExp(r'\.(odt|txt|md)$', caseSensitive: false), '')
              .replaceAll('-', ' ')
              .replaceAll('_', ' ');
        }
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Texte extrait de « ${file.name} » (${extracted.length} caractères).'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lecture document : $e')),
      );
    }
  }

  Future<void> _pickVideo() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['mp4', 'm4v', 'mov', 'webm'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final byteLen = (await file.length()) ?? bytes.lengthInBytes;
      setState(() {
        _videoNameCtrl.text = file.name.replaceAll(' ', '-').toLowerCase();
        _videoBytes = bytes;
        final mb = (byteLen / (1024 * 1024)).toStringAsFixed(1);
        _videoFileLabel = '${file.name} ($mb Mo)';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur vidéo : $e')),
      );
    }
  }

  Future<void> _generateAndCopyPrompt() async {
    if (_rawTextCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Importez un fichier .odt/.txt ou collez vos notes d’abord.'),
        ),
      );
      return;
    }
    final prompt = buildAiFichePrompt(
      rawSourceText: _rawTextCtrl.text,
      suggestedTitle: _titleCtrl.text,
      videoFilename: _videoNameCtrl.text,
    );
    setState(() => _promptCtrl.text = prompt);
    await Clipboard.setData(ClipboardData(text: prompt));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Prompt IA généré et copié ! Collez-le dans votre IA perso.'),
      ),
    );
  }

  Future<void> _pickJsonFile() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json', 'txt'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() => _aiJsonCtrl.text = utf8.decode(bytes, allowMalformed: true));
      _validateJson();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lecture JSON : $e')),
      );
    }
  }

  void _validateJson() {
    try {
      final payload = parseAiFicheJson(_aiJsonCtrl.text);
      setState(() {
        _parsed = payload;
        _parseError = null;
      });
    } catch (e) {
      setState(() {
        _parsed = null;
        _parseError = e.toString().replaceFirst('FormatException: ', '');
      });
    }
  }

  Future<void> _publishAll() async {
    final payload = _parsed;
    if (payload == null) return;
    setState(() => _publishing = true);
    try {
      await GitHubAdminService.publishFicheAndQuiz(
        payload: payload,
        videoBytes: _videoBytes,
        videoUploadName: _videoNameCtrl.text.trim().isNotEmpty
            ? _videoNameCtrl.text.trim()
            : payload.videoFilename,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Fiche « ${payload.title} » et son quiz publiés sur GitHub !'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur publication : ${e.toString().replaceFirst("Exception: ", "")}')),
      );
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final previewTabs = _parsed == null
        ? const <FicheSectionTab>[]
        : splitFicheIntoTabs(Fiche(_parsed!.fichePath), _parsed!.markdown);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // STEP 1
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
                      '1. Préparer le prompt IA (ODT + vidéo)',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Importez un fichier LibreOffice (.odt) ou collez vos notes non formalisées. Le prompt généré contient le modèle JSON exact de Clic30 (fiche + quiz).',
                      style: TextStyle(color: p.muted, fontSize: 12.5),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickDocument,
                          icon: const Icon(Icons.upload_file),
                          label: const Text('Importer .odt / .txt / .md'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _pickVideo,
                          icon: const Icon(Icons.video_file),
                          label: Text(
                            _videoFileLabel == null
                                ? 'Associer une vidéo (.mp4)'
                                : _videoFileLabel!,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _titleCtrl,
                      style: TextStyle(color: p.text),
                      decoration: const InputDecoration(
                        labelText: 'Titre souhaité de la fiche',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _videoNameCtrl,
                      style: TextStyle(color: p.text),
                      decoration: const InputDecoration(
                        labelText: 'Nom du fichier vidéo (ex: reseaux-sociaux.mp4)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _rawTextCtrl,
                      maxLines: 5,
                      style: TextStyle(color: p.text, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Texte brut / notes extraites',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.onAccent,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: _generateAndCopyPrompt,
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Générer & copier le prompt IA'),
                    ),
                    if (_promptCtrl.text.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _promptCtrl,
                        maxLines: 6,
                        readOnly: true,
                        style: TextStyle(
                          color: p.muted,
                          fontSize: 11.5,
                          fontFamily: 'monospace',
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Prompt prêt à coller dans votre IA',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // STEP 2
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
                      '2. Importer & valider la réponse JSON de l’IA',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickJsonFile,
                          icon: const Icon(Icons.file_open),
                          label: const Text('Importer un fichier .json'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _validateJson,
                          icon: const Icon(Icons.verified),
                          label: const Text('Vérifier le JSON'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _aiJsonCtrl,
                      maxLines: 7,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Collez ici la réponse JSON de votre IA',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (_parseError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Erreur de validation : $_parseError',
                        style: const TextStyle(
                          color: Color(0xFFEF4444),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    if (_parsed != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF10B981)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '✅ JSON valide : ${_parsed!.title}',
                              style: TextStyle(
                                color: p.text,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Fiche : ${_parsed!.fichePath}\nQuiz : ${_parsed!.quizPath} (${_parsed!.quiz.questions.length} questions)\nOnglets détectés : ${previewTabs.map((t) => t.label).join(' • ')}',
                              style: TextStyle(color: p.text, fontSize: 12.5, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: _publishing ? null : _publishAll,
                        icon: _publishing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.publish),
                        label: Text(
                          _publishing
                              ? 'Publication en cours…'
                              : 'Publier fiche + quiz sur GitHub',
                        ),
                      ),
                    ],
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
