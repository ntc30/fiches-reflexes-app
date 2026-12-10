import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'fiche_service.dart';

const navy = Color(0xFF0B1F4B);
const sky = Color(0xFF4DA3FF);

void main() => runApp(const App());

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
  if (s.contains('secour') || s.contains('sant')) return Icons.medical_services;
  if (s.contains('route') || s.contains('circ')) return Icons.directions_car;
  if (s.contains('incend') || s.contains('feu')) return Icons.local_fire_department;
  if (s.contains('arme') || s.contains('tir')) return Icons.shield;
  return Icons.folder_special;
}

BoxDecoration get bg => const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [navy, Color(0xFF1B4F9C)]),
    );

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

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Fiches Réflexes')),
        body: Container(
          decoration: bg,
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
              final daily = all[DateTime.now().difference(DateTime(2024)).inDays % all.length];
              return RefreshIndicator(
                onRefresh: refresh,
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  Card(
                    color: sky,
                    child: ListTile(
                      leading: const Icon(Icons.bolt, color: navy, size: 32),
                      title: const Text('Fiche du jour', style: TextStyle(color: navy, fontWeight: FontWeight.bold)),
                      subtitle: Text('${daily.category} · ${daily.title}', style: const TextStyle(color: navy)),
                      onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => FichePage(daily))),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    children: data.entries
                        .map((e) => InkWell(
                              borderRadius: BorderRadius.circular(24),
                              onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => CategoryPage(e.key, e.value))),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: sky, width: 1.5),
                                ),
                                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  Icon(iconFor(e.key), size: 48, color: sky),
                                  const SizedBox(height: 8),
                                  Text(e.key, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                  Text('${e.value.length} fiche(s)', style: const TextStyle(color: Colors.white70)),
                                ]),
                              ),
                            ))
                        .toList(),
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
        body: Container(
          decoration: bg,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: fiches
                .map((f) => Card(
                      color: Colors.white.withOpacity(0.92),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      child: ListTile(
                        leading: Icon(iconFor(name), color: navy),
                        title: Text(f.title, style: const TextStyle(color: navy, fontWeight: FontWeight.w600)),
                        trailing: const Icon(Icons.chevron_right, color: sky),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FichePage(f))),
                      ),
                    ))
                .toList(),
          ),
        ),
      );
}

class FichePage extends StatelessWidget {
  final Fiche fiche;
  const FichePage(this.fiche, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(fiche.title)),
        body: Container(
          decoration: bg,
          child: FutureBuilder<String>(
            future: FicheService.loadContent(fiche),
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(color: sky));
              }
              if (s.hasError) {
                return const Center(child: Text('Fiche indisponible', style: TextStyle(color: Colors.white)));
              }
              return Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                child: Markdown(data: s.data!),
              );
            },
          ),
        ),
      );
}
