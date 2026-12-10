import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'fiche_service.dart';
import 'phone_links.dart';

const navy = Color(0xFF0B1F4B);
const sky = Color(0xFF4DA3FF);

class Prefs {
  static final favorites = ValueNotifier<Set<String>>({});
  static final textScale = ValueNotifier<double>(1.0);
  static final contrast = ValueNotifier<bool>(false);

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    favorites.value = (p.getStringList('favs') ?? []).toSet();
    textScale.value = p.getDouble('scale') ?? 1.0;
    contrast.value = p.getBool('contrast') ?? false;
  }

  static Future<void> toggleFav(String path) async {
    final s = {...favorites.value};
    if (!s.add(path)) s.remove(path);
    favorites.value = s;
    final p = await SharedPreferences.getInstance();
    await p.setStringList('favs', s.toList());
  }

  static Future<void> setScale(double v) async {
    textScale.value = v;
    final p = await SharedPreferences.getInstance();
    await p.setDouble('scale', v);
  }

  static Future<void> setContrast(bool v) async {
    contrast.value = v;
    final p = await SharedPreferences.getInstance();
    await p.setBool('contrast', v);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prefs.load();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Fiches Réflexes',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: navy, primary: navy, secondary: sky),
          appBarTheme: const AppBarTheme(backgroundColor: navy, foregroundColor: Colors.white),
        ),
        home: const HomePage(),
      );
}

IconData iconFor(String c) {
  final s = c.toLowerCase();
  if (s.contains('secour') || s.contains('sant') || s.contains('medic')) return Icons.medical_services;
  if (s.contains('urgen') || s.contains('num') || s.contains('tel')) return Icons.phone_in_talk;
  if (s.contains('ducat') || s.contains('cole') || s.contains('forma')) return Icons.school;
  if (s.contains('route') || s.contains('circ') || s.contains('auto') || s.contains('vehic')) return Icons.directions_car;
  if (s.contains('incend') || s.contains('feu')) return Icons.local_fire_department;
  if (s.contains('arme') || s.contains('tir') || s.contains('curit')) return Icons.shield;
  if (s.contains('exemple')) return Icons.lightbulb;
  return Icons.folder_special;
}

int _stableHash(String s) {
  var x = 7;
  for (final u in s.codeUnits) {
    x = (x * 31 + u) & 0x7FFFFFFF;
  }
  return x;
}

Fiche pickDaily(List<Fiche> all) {
  final n = DateTime.now();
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

String _norm(String s) {
  const m = {'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'à': 'a', 'â': 'a', 'î': 'i', 'ï': 'i', 'ô': 'o', 'ù': 'u', 'û': 'u', 'ü': 'u', 'ç': 'c'};
  var o = s.toLowerCase();
  m.forEach((k, v) => o = o.replaceAll(k, v));
  return o;
}

class FicheSearch extends SearchDelegate<void> {
  final List<Fiche> all;
  late final Future<Map<String, String>> contents = FicheService.loadAll(all);
  FicheSearch(this.all) : super(searchFieldLabel: 'Rechercher dans les fiches');

  @override
  List<Widget> buildActions(BuildContext context) => [IconButton(icon: const Icon(Icons.clear), onPressed: () => query = '')];

  @override
  Widget buildLeading(BuildContext context) => IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => close(context, null));

  @override
  Widget buildResults(BuildContext context) => _list(context);

  @override
  Widget buildSuggestions(BuildContext context) => _list(context);

  Widget _list(BuildContext context) {
    final q = _norm(query.trim());
    return FutureBuilder<Map<String, String>>(
      future: contents,
      builder: (_, snap) {
        final texts = snap.data ?? const <String, String>{};
        final rows = <Widget>[];
        for (final f in all) {
          final inTitle = q.isEmpty || _norm(f.title).contains(q) || _norm(f.category).contains(q);
          String? snippet;
          if (q.isNotEmpty) {
            final plain = (texts[f.path] ?? '').replaceAll(RegExp(r'[#*_>|`\[\]]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
            final i = _norm(plain).indexOf(q);
            if (i >= 0) {
              final start = i > 30 ? i - 30 : 0;
              final end = (i + q.length + 50) < plain.length ? (i + q.length + 50) : plain.length;
              snippet = '…${plain.substring(start, end)}…';
            }
          }
          if (!inTitle && snippet == null) continue;
          rows.add(ListTile(
            leading: Icon(iconFor(f.category)),
            title: Text(f.title),
            subtitle: Text(snippet ?? f.category, maxLines: 2, overflow: TextOverflow.ellipsis),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FichePage(f))),
          ));
        }
        return ListView(children: [
          if (snap.connectionState != ConnectionState.done) const LinearProgressIndicator(),
          if (rows.isEmpty && snap.connectionState == ConnectionState.done)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Aucune fiche trouvée'))),
          ...rows,
        ]);
      },
    );
  }
}

class AppBackground extends StatelessWidget {
  final Widget child;
  final IconData? watermark;
  const AppBackground({super.key, required this.child, this.watermark});

  Widget _circle(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF071336), navy, Color(0xFF1B4F9C)],
          ),
        ),
        child: Stack(children: [
          Positioned(top: -80, right: -60, child: _circle(240, sky.withOpacity(0.12))),
          Positioned(bottom: -100, left: -80, child: _circle(300, Colors.white.withOpacity(0.06))),
          Positioned(top: 260, left: -50, child: _circle(120, sky.withOpacity(0.08))),
          if (watermark != null)
            Positioned(
              bottom: 30,
              right: -30,
              child: Icon(watermark, size: 240, color: Colors.white.withOpacity(0.05)),
            ),
          SafeArea(child: child),
        ]),
      );
}

class FlashTile extends StatefulWidget {
  final Widget Function(Color fg, Color accent) builder;
  final VoidCallback onTap;
  final double radius;
  const FlashTile({super.key, required this.builder, required this.onTap, this.radius = 24});
  @override
  State<FlashTile> createState() => _FlashTileState();
}

class _FlashTileState extends State<FlashTile> {
  bool flash = false;

  Future<void> _tap() async {
    setState(() => flash = true);
    await Future.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    widget.onTap();
    await Future.delayed(const Duration(milliseconds: 150));
    if (mounted) setState(() => flash = false);
  }

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        decoration: BoxDecoration(
          color: flash ? Colors.white : Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(widget.radius),
          border: Border.all(color: flash ? Colors.white : sky, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: flash ? Colors.white.withOpacity(0.6) : Colors.black26,
              blurRadius: flash ? 20 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(widget.radius),
            splashColor: Colors.white24,
            onTap: flash ? null : _tap,
            child: widget.builder(flash ? navy : Colors.white, flash ? navy : sky),
          ),
        ),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<Map<String, List<Fiche>>> future = FicheService.loadIndex();

  Future<void> refresh() async {
    setState(() => future = FicheService.loadIndex());
    await future;
  }

  Future<void> _search() async {
    try {
      final d = await future;
      if (!mounted) return;
      showSearch(context: context, delegate: FicheSearch(d.values.expand((e) => e).toList()));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Fiches Réflexes'),
          actions: [IconButton(tooltip: 'Rechercher', icon: const Icon(Icons.search), onPressed: _search)],
        ),
        body: AppBackground(
          watermark: Icons.bolt,
          child: FutureBuilder<Map<String, List<Fiche>>>(
            future: future,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(color: sky));
              }
              if (s.hasError || s.data!.isEmpty) {
                return Center(child: TextButton(onPressed: refresh, child: const Text('Aucune fiche. Réessayer', style: TextStyle(color: Colors.white))));
              }
              final data = s.data!;
              final all = data.values.expand((e) => e).toList();
              final daily = pickDaily(all);
              return RefreshIndicator(
                onRefresh: refresh,
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  FlashTile(
                    radius: 20,
                    onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => FichePage(daily))),
                    builder: (fg, accent) => ListTile(
                      leading: Icon(Icons.bolt, color: accent, size: 32),
                      title: Text('Fiche du jour', style: TextStyle(color: fg, fontWeight: FontWeight.bold)),
                      subtitle: Text('${daily.category} · ${daily.title}', style: TextStyle(color: fg)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ValueListenableBuilder<Set<String>>(
                    valueListenable: Prefs.favorites,
                    builder: (_, favs, __) {
                      final fl = all.where((f) => favs.contains(f.path)).toList();
                      if (fl.isEmpty) return const SizedBox.shrink();
                      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Padding(
                          padding: EdgeInsets.only(left: 4, bottom: 10),
                          child: Text('Favoris', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                        ),
                        ...fl.map((f) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: FlashTile(
                                radius: 20,
                                onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => FichePage(f))),
                                builder: (fg, accent) => ListTile(
                                  leading: Icon(Icons.star, color: accent),
                                  title: Text(f.title, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
                                  subtitle: Text(f.category, style: TextStyle(color: fg.withOpacity(0.7))),
                                ),
                              ),
                            )),
                        const SizedBox(height: 4),
                      ]);
                    },
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 10),
                    child: Text('Dossiers', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  ),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    children: data.entries
                        .map((e) => FlashTile(
                              onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => CategoryPage(e.key, e.value))),
                              builder: (fg, accent) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Icon(iconFor(e.key), size: 48, color: accent),
                                const SizedBox(height: 8),
                                Text(e.key, textAlign: TextAlign.center, style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.bold)),
                                Text('${e.value.length} fiche(s)', style: TextStyle(color: fg.withOpacity(0.7))),
                              ]),
                            ))
                        .toList(),
                  ),
                  FutureBuilder<PackageInfo>(
                    future: PackageInfo.fromPlatform(),
                    builder: (_, v) => Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Center(
                        child: Text(
                          v.hasData ? 'Version ${v.data!.version}${v.data!.buildNumber.isEmpty ? '' : ' (build ${v.data!.buildNumber})'}' : '',
                          style: const TextStyle(color: Colors.white38, fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                ]),
              );
            },
          ),
        ),
      );
}

class CategoryPage extends StatelessWidget {
  final String name;
  final List<Fiche> fiches;
  const CategoryPage(this.name, this.fiches, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(name)),
        body: AppBackground(
          watermark: iconFor(name),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: sky.withOpacity(0.6)),
                ),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(color: sky, shape: BoxShape.circle),
                    child: Icon(iconFor(name), color: navy, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                      Text('${fiches.length} fiche(s)', style: const TextStyle(color: Colors.white70)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 18),
              ...fiches.map((f) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FlashTile(
                      radius: 20,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FichePage(f))),
                      builder: (fg, accent) => ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        leading: Icon(iconFor(name), color: accent),
                        title: Text(f.title, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
                        trailing: Icon(Icons.chevron_right, color: accent),
                      ),
                    ),
                  )),
            ],
          ),
        ),
      );
}

class FichePage extends StatelessWidget {
  final Fiche fiche;
  const FichePage(this.fiche, {super.key});

  MarkdownStyleSheet get _style => MarkdownStyleSheet(
        h1: const TextStyle(color: sky, fontSize: 28, fontWeight: FontWeight.w800),
        h2: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        h3: const TextStyle(color: sky, fontSize: 18, fontWeight: FontWeight.bold),
        p: const TextStyle(color: Colors.white, fontSize: 16, height: 1.5),
        listBullet: const TextStyle(color: sky, fontSize: 16, fontWeight: FontWeight.bold),
        strong: const TextStyle(color: sky, fontWeight: FontWeight.bold),
        em: const TextStyle(color: Colors.white70, fontStyle: FontStyle.italic),
        a: const TextStyle(color: sky, decoration: TextDecoration.underline),
        blockquote: const TextStyle(color: Colors.white),
        blockquotePadding: const EdgeInsets.all(12),
        blockquoteDecoration: BoxDecoration(
          color: sky.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
          border: const Border(left: BorderSide(color: sky, width: 4)),
        ),
        code: const TextStyle(color: sky, backgroundColor: Colors.black26),
        codeblockDecoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(12),
        ),
        horizontalRuleDecoration: BoxDecoration(
          border: Border(top: BorderSide(color: sky.withOpacity(0.5))),
        ),
        tableHead: const TextStyle(color: sky, fontWeight: FontWeight.bold),
        tableBody: const TextStyle(color: Colors.white),
        tableBorder: TableBorder.all(color: sky.withOpacity(0.4), borderRadius: BorderRadius.circular(8)),
        tableCellsPadding: const EdgeInsets.all(8),
      );

  Widget _image(Uri uri, String? title, String? alt) {
    final url = uri.hasScheme ? uri : Uri.parse(fiche.rawUrl).resolveUri(uri);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: CachedNetworkImage(
          imageUrl: url.toString(),
          fit: BoxFit.contain,
          placeholder: (c, u) => const SizedBox(height: 120, child: Center(child: CircularProgressIndicator(color: sky))),
          errorWidget: (c, u, e) => Text(alt ?? 'Image indisponible', style: const TextStyle(color: Colors.white54)),
        ),
      ),
    );
  }

  void _settings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: navy,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Taille du texte', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ValueListenableBuilder<double>(
            valueListenable: Prefs.textScale,
            builder: (_, v, __) => Slider(
              value: v,
              min: 0.8,
              max: 1.8,
              divisions: 10,
              label: '${(v * 100).round()} %',
              activeColor: sky,
              onChanged: Prefs.setScale,
            ),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: Prefs.contrast,
            builder: (_, v, __) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: sky,
              title: const Text('Contraste élevé', style: TextStyle(color: Colors.white)),
              value: v,
              onChanged: Prefs.setContrast,
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(fiche.title),
          actions: [
            ValueListenableBuilder<Set<String>>(
              valueListenable: Prefs.favorites,
              builder: (_, favs, __) => IconButton(
                tooltip: 'Favori',
                icon: Icon(favs.contains(fiche.path) ? Icons.star : Icons.star_border),
                onPressed: () => Prefs.toggleFav(fiche.path),
              ),
            ),
            IconButton(tooltip: 'Affichage', icon: const Icon(Icons.text_fields), onPressed: () => _settings(context)),
          ],
        ),
        body: AppBackground(
          watermark: iconFor(fiche.category),
          child: FutureBuilder<List<String?>>(
            future: Future.wait<String?>([FicheService.loadContent(fiche), FicheService.loadDate(fiche)]),
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(color: sky));
              }
              if (s.hasError || s.data![0] == null) {
                return const Center(child: Text('Fiche indisponible', style: TextStyle(color: Colors.white)));
              }
              final content = linkifyPhones(s.data![0]!);
              final date = s.data![1];
              return ValueListenableBuilder<bool>(
                valueListenable: Prefs.contrast,
                builder: (_, hc, __) => ValueListenableBuilder<double>(
                  valueListenable: Prefs.textScale,
                  builder: (_, scale, __) => Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: hc ? Colors.black : Colors.white.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: hc ? Colors.white : sky.withOpacity(0.6)),
                    ),
                    child: Column(children: [
                      Expanded(
                        child: MediaQuery(
                          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
                          child: Markdown(
                            data: content,
                            padding: const EdgeInsets.all(20),
                            styleSheet: _style,
                            imageBuilder: _image,
                            onTapLink: (_, href, __) async {
                              final uri = Uri.tryParse(href ?? '');
                              if (uri == null) return;

                              if (uri.scheme != 'tel' ||
                                  uri.hasQuery ||
                                  uri.hasFragment ||
                                  !RegExp(r'^\+?[0-9]{2,15}$').hasMatch(uri.path)) {
                                return;
                              }

                              try {
                                if (await launchUrl(uri, mode: LaunchMode.externalApplication, webOnlyWindowName: '_self')) return;
                              } catch (_) {}

                              if (!c.mounted) return;
                              ScaffoldMessenger.of(c).showSnackBar(
                                SnackBar(content: Text('Impossible d’ouvrir Téléphone. Numéro : ${uri.path}')),
                              );
                            },
                          ),
                        ),
                      ),
                      if (date != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                          child: Text('Mise à jour : $date', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                        ),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      );
}
