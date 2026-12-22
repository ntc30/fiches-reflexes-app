import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../branding.dart';
import '../featured_service.dart';
import '../fiche_service.dart';
import '../prefs.dart';
import '../pwa_install.dart';
import '../quiz_data.dart';
import '../widgets/app_background.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/emergency_sheet.dart';
import '../widgets/fiche_card.dart';
import '../widgets/install_sheet.dart';
import 'package:url_launcher/url_launcher.dart';
import 'admin_page.dart';
import 'fiche_page.dart';
import 'quiz_hub_page.dart';

int _stableHash(String s) {
  var x = 7;
  for (final u in s.codeUnits) {
    x = (x * 31 + u) & 0x7FFFFFFF;
  }
  return x;
}

Fiche pickDaily(List<Fiche> all, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final day = '${n.year}-${n.month}-${n.day}';
  var best = all.first;
  var bestHash = _stableHash('$day|${best.path}');
  for (final f in all.skip(1)) {
    final h = _stableHash('$day|${f.path}');
    if (h < bestHash || (h == bestHash && f.path.compareTo(best.path) < 0)) {
      best = f;
      bestHash = h;
    }
  }
  return best;
}

class FicheSearch extends SearchDelegate<void> {
  final List<Fiche> all;
  late final Future<Map<String, String>> contents = FicheService.loadAll(all);

  FicheSearch(this.all) : super(searchFieldLabel: 'Rechercher dans les fiches');

  @override
  List<Widget> buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(
            tooltip: 'Effacer',
            icon: const Icon(Icons.clear),
            onPressed: () => query = '',
          ),
      ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
        tooltip: 'Retour',
        icon: const Icon(Icons.arrow_back),
        onPressed: () => close(context, null),
      );

  @override
  Widget buildResults(BuildContext context) => _list(context);

  @override
  Widget buildSuggestions(BuildContext context) => _list(context);

  Widget _list(BuildContext context) {
    final q = foldText(query.trim());
    return FutureBuilder<Map<String, String>>(
      future: contents,
      builder: (_, snap) {
        final texts = snap.data ?? const <String, String>{};
        final rows = <Widget>[];
        for (final f in all) {
          final body = texts[f.path] ?? FicheService.cachedContentOf(f) ?? '';
          final title = extractTitleFromMarkdown(body) ?? f.title;
          final inTitle = q.isEmpty ||
              foldText(title).contains(q) ||
              foldText(f.fallbackTitle).contains(q);
          String? snippet;
          if (q.isNotEmpty && body.isNotEmpty) {
            final plain = body
                .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
                .replaceAll(RegExp(r'[#*_>|`\[\]]'), ' ')
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim();
            final i = foldText(plain).indexOf(q);
            if (i >= 0) {
              final start = i > 30 ? i - 30 : 0;
              final end = (i + q.length + 50) < plain.length
                  ? (i + q.length + 50)
                  : plain.length;
              snippet = '…${plain.substring(start, end)}…';
            }
          }
          if (!inTitle && snippet == null) continue;
          rows.add(ListTile(
            leading: const Icon(Icons.description),
            title: Text(title),
            subtitle: snippet == null
                ? null
                : Text(snippet, maxLines: 2, overflow: TextOverflow.ellipsis),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FichePage(f.copyWith(cachedTitle: title)),
              ),
            ),
          ));
        }
        return ListView(children: [
          if (snap.connectionState != ConnectionState.done)
            const LinearProgressIndicator(),
          if (rows.isEmpty && snap.connectionState == ConnectionState.done)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('Aucune fiche trouvée')),
            ),
          ...rows,
        ]);
      },
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<Fiche>> _future = _loadAndPreload(forceRefresh: false);
  FeaturedItem? _featured;
  bool _gridMode = false;
  final ScrollController _carouselCtrl = ScrollController();

  @override
  void dispose() {
    _carouselCtrl.dispose();
    super.dispose();
  }

  void _scrollCarousel(double delta) {
    if (!_carouselCtrl.hasClients) return;
    final target = (_carouselCtrl.offset + delta).clamp(
      0.0,
      _carouselCtrl.position.maxScrollExtent,
    );
    _carouselCtrl.animateTo(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  Future<List<Fiche>> _loadAndPreload({required bool forceRefresh}) async {
    final list = await FicheService.loadAllFiches(forceRefresh: forceRefresh);
    _preloadInBackground(list, forceRefresh: forceRefresh);
    return list;
  }

  Future<void> _preloadInBackground(
    List<Fiche> list, {
    required bool forceRefresh,
  }) async {
    await Future.wait([
      FicheService.loadAll(list, forceRefresh: forceRefresh),
      loadDynamicQuizzes(forceRefresh: forceRefresh),
      FeaturedService.load(forceRefresh: forceRefresh).then((item) {
        _featured = item;
      }),
    ]);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _openAdmin() async {
    List<Fiche> list = const [];
    try {
      list = await _future;
    } catch (_) {}
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AdminPage(fiches: list)),
    );
    if (!mounted) return;
    // Reload featured banner & list after returning from Admin
    _refresh();
  }

  Future<void> _openFeatured(BuildContext c, FeaturedItem item, List<Fiche> all) async {
    if (item.type == FeaturedType.fiche && item.fichePath != null) {
      final target = all.where((f) => f.path == item.fichePath).firstOrNull ??
          Fiche(item.fichePath!, cachedTitle: item.title);
      Navigator.push(c, MaterialPageRoute(builder: (_) => FichePage(target)));
      return;
    }
    if (item.url != null) {
      final uri = Uri.tryParse(item.url!);
      if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
        try {
          await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
            webOnlyWindowName: '_blank',
          );
        } catch (_) {}
      }
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _loadAndPreload(forceRefresh: true);
    });
    try {
      await _future;
    } catch (_) {}
  }

  Future<void> _search() async {
    try {
      final d = await _future;
      if (!mounted) return;
      showSearch(context: context, delegate: FicheSearch(d));
    } catch (_) {}
  }

  void _openQuizHub() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const QuizHubPage()),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Prefs.revision,
        builder: (context, _, __) {
          final p = Prefs.palette;
          final dailyQuiz = pickDailyQuiz();
          return Scaffold(
            appBar: AppBar(
              backgroundColor: p.appBarBg,
              foregroundColor: p.appBarFg,
              centerTitle: true,
              toolbarHeight: 82,
              shape: Border(bottom: BorderSide(color: p.navBorder)),
              leadingWidth: 56,
              leading: IconButton(
                tooltip: 'Numéros d’urgence',
                icon: const Icon(Icons.emergency, color: Color(0xFFFF5252)),
                onPressed: () => showEmergencySheet(context, palette: p),
              ),
              title: GestureDetector(
                onLongPress: _openAdmin,
                child: ClicTitle(palette: p),
              ),
              actions: [
                IconButton(
                  tooltip: 'Rechercher',
                  icon: const Icon(Icons.search),
                  onPressed: _search,
                ),
              ],
            ),
            bottomNavigationBar: ClicBottomNavBar(
              palette: p,
              activeIndex: 0,
              onHome: () {},
              onQuiz: _openQuizHub,
            ),
            body: AppBackground(
              palette: p,
              watermark: Icons.bolt,
              child: FutureBuilder<List<Fiche>>(
                future: _future,
                builder: (c, s) {
                  if (s.connectionState != ConnectionState.done) {
                    return Center(
                      child: CircularProgressIndicator(color: p.accent),
                    );
                  }
                  if (s.hasError || s.data == null || s.data!.isEmpty) {
                    return Center(
                      child: TextButton.icon(
                        onPressed: _refresh,
                        icon: Icon(Icons.refresh, color: p.text),
                        label: Text(
                          'Aucune fiche. Réessayer',
                          style: TextStyle(color: p.text),
                        ),
                      ),
                    );
                  }

                  final all = s.data!
                      .map((f) => f.copyWith(cachedTitle: FicheService.cachedTitleOf(f)))
                      .toList()
                    ..sort((a, b) => naturalCompare(a.title, b.title));

                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1000),
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            // SOS quick-access banner
                            FlashTile(
                              radius: 18,
                              palette: p,
                              backgroundColor: p.sosBg,
                              borderColor: p.sosBorder,
                              onTap: () => showEmergencySheet(c, palette: p),
                              builder: (_, __) => ListTile(
                                leading: const Icon(
                                  Icons.emergency,
                                  color: Color(0xFFEF4444),
                                  size: 28,
                                ),
                                title: Text(
                                  'Besoin d’aide maintenant ?',
                                  style: TextStyle(
                                    color: p.sosText,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                subtitle: Text(
                                  '17 • 114 • 119 • 3018 • 3114 • 3919 • 3928',
                                  style: TextStyle(
                                    color: p.sosText.withValues(alpha: 0.85),
                                    fontSize: 12.5,
                                  ),
                                ),
                                trailing: Icon(
                                  Icons.chevron_right,
                                  color: p.sosText,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Featured fiche or info banner (controlled by MPF30 team)
                            if (_featured != null && _featured!.enabled) ...[
                              FlashTile(
                                radius: 18,
                                palette: p,
                                borderColor: p.accent,
                                onTap: () => _openFeatured(c, _featured!, all),
                                builder: (fg, accent) => Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: accent,
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            _featured!.badge,
                                            style: TextStyle(
                                              color: p.onAccent,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        Icon(
                                          _featured!.type == FeaturedType.info
                                              ? Icons.campaign
                                              : Icons.arrow_forward,
                                          size: 18,
                                          color: accent,
                                        ),
                                      ]),
                                      const SizedBox(height: 8),
                                      Text(
                                        _featured!.title,
                                        style: TextStyle(
                                          color: fg,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      if (_featured!.note.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          _featured!.note,
                                          style: TextStyle(
                                            color: p.muted,
                                            fontSize: 13.5,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],

                            // Quiz du jour
                            FlashTile(
                              radius: 18,
                              palette: p,
                              onTap: () => Navigator.push(
                                c,
                                MaterialPageRoute(
                                  builder: (_) => QuizPlayerPage(quiz: dailyQuiz),
                                ),
                              ),
                              builder: (fg, accent) => ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: accent.withValues(alpha: 0.16),
                                  foregroundColor: accent,
                                  child: const Icon(Icons.quiz),
                                ),
                                title: Text(
                                  'Quiz réflexe du jour',
                                  style: TextStyle(
                                    color: fg,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                subtitle: Text(
                                  '${dailyQuiz.title} • ${dailyQuiz.questions.length} questions',
                                  style: TextStyle(color: p.muted),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Jouer',
                                    style: TextStyle(
                                      color: p.onAccent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Favorites
                            ValueListenableBuilder<Set<String>>(
                              valueListenable: Prefs.favorites,
                              builder: (_, favs, __) {
                                final fl = all
                                    .where((f) => favs.contains(f.path))
                                    .toList();
                                if (fl.isEmpty) return const SizedBox.shrink();
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        left: 4,
                                        bottom: 10,
                                      ),
                                      child: Text(
                                        'Favoris',
                                        style: TextStyle(
                                          color: p.text,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    ...fl.map(
                                      (f) => Padding(
                                        padding: const EdgeInsets.only(bottom: 10),
                                        child: FlashTile(
                                          radius: 18,
                                          palette: p,
                                          onTap: () => Navigator.push(
                                            c,
                                            MaterialPageRoute(
                                              builder: (_) => FichePage(f),
                                            ),
                                          ),
                                          builder: (fg, accent) => ListTile(
                                            leading: Icon(Icons.star, color: accent),
                                            title: Text(
                                              f.title,
                                              style: TextStyle(
                                                color: fg,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            trailing: Icon(
                                              Icons.chevron_right,
                                              color: accent,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                  ],
                                );
                              },
                            ),

                            // All fiches (horizontal carousel by default, optional grid toggle)
                            Padding(
                              padding: const EdgeInsets.only(left: 4, bottom: 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Fiches réflexes',
                                      style: TextStyle(
                                        color: p.text,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (!_gridMode && all.length > 2) ...[
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'Précédent',
                                      icon: Icon(Icons.chevron_left, color: p.muted),
                                      onPressed: () => _scrollCarousel(-220),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'Suivant',
                                      icon: Icon(Icons.chevron_right, color: p.muted),
                                      onPressed: () => _scrollCarousel(220),
                                    ),
                                  ],
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: _gridMode
                                        ? 'Afficher en carrousel'
                                        : 'Afficher en grille',
                                    icon: Icon(
                                      _gridMode
                                          ? Icons.view_carousel_outlined
                                          : Icons.grid_view,
                                      color: p.accent,
                                    ),
                                    onPressed: () =>
                                        setState(() => _gridMode = !_gridMode),
                                  ),
                                ],
                              ),
                            ),
                            if (_gridMode)
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 260,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 0.96,
                                ),
                                itemCount: all.length,
                                itemBuilder: (_, i) {
                                  final f = all[i];
                                  final body = FicheService.cachedContentOf(f);
                                  return FicheCard(
                                    f,
                                    hasVideo:
                                        FicheService.cachedHasVideoOf(f) ?? false,
                                    snippets: body == null
                                        ? const []
                                        : extractPreviewSnippets(body),
                                    staggerIndex: i,
                                    palette: p,
                                    onTap: () => Navigator.push(
                                      c,
                                      MaterialPageRoute(
                                        builder: (_) => FichePage(f),
                                      ),
                                    ),
                                  );
                                },
                              )
                            else
                              SizedBox(
                                height: 224,
                                child: ScrollConfiguration(
                                  behavior: ScrollConfiguration.of(c).copyWith(
                                    dragDevices: {
                                      PointerDeviceKind.touch,
                                      PointerDeviceKind.mouse,
                                      PointerDeviceKind.trackpad,
                                    },
                                  ),
                                  child: ListView.separated(
                                    controller: _carouselCtrl,
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: all.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(width: 12),
                                    itemBuilder: (_, i) {
                                      final f = all[i];
                                      final body = FicheService.cachedContentOf(f);
                                      return SizedBox(
                                        width: 204,
                                        child: FicheCard(
                                          f,
                                          hasVideo:
                                              FicheService.cachedHasVideoOf(f) ??
                                                  false,
                                          snippets: body == null
                                              ? const []
                                              : extractPreviewSnippets(body),
                                          staggerIndex: i,
                                          palette: p,
                                          onTap: () => Navigator.push(
                                            c,
                                            MaterialPageRoute(
                                              builder: (_) => FichePage(f),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            if (isPwaInstallAvailable()) ...[
                              const SizedBox(height: 16),
                              FlashTile(
                                radius: 18,
                                palette: p,
                                borderColor: p.accent,
                                onTap: () => showInstallSheet(c, palette: p),
                                builder: (fg, accent) => ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: accent.withValues(alpha: 0.16),
                                    foregroundColor: accent,
                                    child: const Icon(Icons.install_mobile),
                                  ),
                                  title: Text(
                                    'Installer Clic30 sur mon téléphone',
                                    style: TextStyle(
                                      color: fg,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Compatible iPhone & Android — accès rapide en 1 clic',
                                    style: TextStyle(color: p.muted, fontSize: 12),
                                  ),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'Installer',
                                      style: TextStyle(
                                        color: p.onAccent,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            FutureBuilder<PackageInfo>(
                              future: PackageInfo.fromPlatform(),
                              builder: (_, v) => Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: Center(
                                  child: GestureDetector(
                                    onLongPress: _openAdmin,
                                    child: Text(
                                      v.hasData
                                          ? 'Version ${v.data!.version}${v.data!.buildNumber.isEmpty ? '' : ' (build ${v.data!.buildNumber})'}'
                                          : '',
                                      style: TextStyle(
                                        color: p.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      );
}
