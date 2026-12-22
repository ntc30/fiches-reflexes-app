import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../branding.dart';
import '../fiche_service.dart';
import '../prefs.dart';
import '../widgets/app_background.dart';
import '../widgets/emergency_sheet.dart';
import '../widgets/fiche_card.dart';
import 'fiche_page.dart';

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
              MaterialPageRoute(builder: (_) => FichePage(f.copyWith(cachedTitle: title))),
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

  Future<List<Fiche>> _loadAndPreload({required bool forceRefresh}) async {
    final list = await FicheService.loadAllFiches(forceRefresh: forceRefresh);
    // Warm up content cache in the background for offline use, accented titles,
    // video badges, and instant search (without downloading any MP4 video).
    _preloadInBackground(list, forceRefresh: forceRefresh);
    return list;
  }

  Future<void> _preloadInBackground(List<Fiche> list, {required bool forceRefresh}) async {
    await FicheService.loadAll(list, forceRefresh: forceRefresh);
    if (!mounted) return;
    setState(() {});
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

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: Prefs.contrast,
        builder: (context, hc, _) => Scaffold(
          appBar: AppBar(
            backgroundColor: hc ? Colors.black : navy,
            centerTitle: true,
            toolbarHeight: 88,
            leadingWidth: 56,
            leading: IconButton(
              tooltip: 'Numéros d’urgence',
              icon: const Icon(Icons.emergency, color: Color(0xFFFF6E6E)),
              onPressed: () => showEmergencySheet(context, highContrast: hc),
            ),
            title: const ClicTitle(),
            actions: [
              IconButton(
                tooltip: 'Rechercher',
                icon: const Icon(Icons.search),
                onPressed: _search,
              ),
            ],
          ),
          body: AppBackground(
            watermark: Icons.bolt,
            highContrast: hc,
            child: FutureBuilder<List<Fiche>>(
              future: _future,
              builder: (c, s) {
                if (s.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: sky),
                  );
                }
                if (s.hasError || s.data == null || s.data!.isEmpty) {
                  return Center(
                    child: TextButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      label: const Text(
                        'Aucune fiche. Réessayer',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  );
                }

                // Refresh titles from in-memory metadata loaded in background.
                final all = s.data!
                    .map((f) => f.copyWith(cachedTitle: FicheService.cachedTitleOf(f)))
                    .toList()
                  ..sort((a, b) => naturalCompare(a.title, b.title));
                final daily = pickDaily(all);

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1000),
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          FlashTile(
                            radius: 20,
                            highContrast: hc,
                            onTap: () => showEmergencySheet(c, highContrast: hc),
                            builder: (fg, accent) => ListTile(
                              leading: const Icon(
                                Icons.emergency,
                                color: Color(0xFFFF5252),
                                size: 30,
                              ),
                              title: Text(
                                'Besoin d’aide maintenant ?',
                                style: TextStyle(
                                  color: fg,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              subtitle: Text(
                                '17 • 114 • 119 • 3018 • 3114 • 3919 • 3928',
                                style: TextStyle(color: fg.withValues(alpha: 0.85)),
                              ),
                              trailing: Icon(Icons.chevron_right, color: accent),
                            ),
                          ),
                          const SizedBox(height: 12),
                          FlashTile(
                            radius: 20,
                            highContrast: hc,
                            onTap: () => Navigator.push(
                              c,
                              MaterialPageRoute(builder: (_) => FichePage(daily)),
                            ),
                            builder: (fg, accent) => ListTile(
                              leading: Icon(Icons.bolt, color: accent, size: 32),
                              title: Text(
                                'Fiche du jour',
                                style: TextStyle(color: fg, fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(daily.title, style: TextStyle(color: fg)),
                              trailing: Icon(Icons.chevron_right, color: accent),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ValueListenableBuilder<Set<String>>(
                            valueListenable: Prefs.favorites,
                            builder: (_, favs, __) {
                              final fl = all.where((f) => favs.contains(f.path)).toList();
                              if (fl.isEmpty) return const SizedBox.shrink();
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(left: 4, bottom: 10),
                                    child: Text(
                                      'Favoris',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  ...fl.map(
                                    (f) => Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: FlashTile(
                                        radius: 20,
                                        highContrast: hc,
                                        onTap: () => Navigator.push(
                                          c,
                                          MaterialPageRoute(builder: (_) => FichePage(f)),
                                        ),
                                        builder: (fg, accent) => ListTile(
                                          leading: Icon(Icons.star, color: accent),
                                          title: Text(
                                            f.title,
                                            style: TextStyle(
                                              color: fg,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          trailing: Icon(Icons.chevron_right, color: accent),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                ],
                              );
                            },
                          ),
                          const Padding(
                            padding: EdgeInsets.only(left: 4, bottom: 10),
                            child: Text(
                              'Fiches',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 260,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              childAspectRatio: 1,
                            ),
                            itemCount: all.length,
                            itemBuilder: (_, i) {
                              final f = all[i];
                              return FicheCard(
                                f,
                                hasVideo: FicheService.cachedHasVideoOf(f) ?? false,
                                highContrast: hc,
                                onTap: () => Navigator.push(
                                  c,
                                  MaterialPageRoute(builder: (_) => FichePage(f)),
                                ),
                              );
                            },
                          ),
                          FutureBuilder<PackageInfo>(
                            future: PackageInfo.fromPlatform(),
                            builder: (_, v) => Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Center(
                                child: Text(
                                  v.hasData
                                      ? 'Version ${v.data!.version}${v.data!.buildNumber.isEmpty ? '' : ' (build ${v.data!.buildNumber})'}'
                                      : '',
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 12,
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
        ),
      );
}
