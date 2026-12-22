import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../fiche_sections.dart';
import '../fiche_service.dart';
import '../pdf_export.dart';
import '../phone_links.dart';
import '../prefs.dart';
import '../stats_service.dart';
import '../theme.dart';
import '../tts_service.dart';
import '../widgets/app_background.dart';
import '../widgets/markdown_br.dart';
import '../widgets/quiz_view.dart';
import '../widgets/responsive_md_table.dart';
import '../widgets/theme_sheet.dart';
import '../widgets/video_box.dart';

class FichePage extends StatefulWidget {
  final Fiche fiche;
  const FichePage(this.fiche, {super.key});

  @override
  State<FichePage> createState() => _FichePageState();
}

class _FichePageState extends State<FichePage> {
  final TtsService _tts = TtsService();
  int _activeTabIndex = 0;

  late Future<List<String?>> _dataFuture = Future.wait<String?>([
    FicheService.loadContent(widget.fiche),
    FicheService.loadDate(widget.fiche),
  ]);

  @override
  void initState() {
    super.initState();
    StatsService.recordFicheView(widget.fiche.path);
  }

  @override
  void dispose() {
    _tts.dispose();
    super.dispose();
  }

  MarkdownStyleSheet _style(ClicPalette p) => MarkdownStyleSheet(
        h1: TextStyle(
          color: p.accent,
          fontSize: 25,
          fontWeight: FontWeight.w800,
        ),
        h2: TextStyle(
          color: p.text,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        h3: TextStyle(
          color: p.accent,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
        p: TextStyle(color: p.text, fontSize: 16, height: 1.5),
        listBullet: TextStyle(
          color: p.accent,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
        strong: TextStyle(color: p.accent, fontWeight: FontWeight.bold),
        em: TextStyle(color: p.muted, fontStyle: FontStyle.italic),
        a: TextStyle(
          color: p.accent,
          decoration: TextDecoration.underline,
          decorationColor: p.accent,
        ),
        blockquote: TextStyle(color: p.text),
        blockquotePadding: const EdgeInsets.all(12),
        blockquoteDecoration: BoxDecoration(
          color: p.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: p.accent, width: 4)),
        ),
        code: TextStyle(
          color: p.accent,
          backgroundColor: p.surfaceAlt,
        ),
        codeblockDecoration: BoxDecoration(
          color: p.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
        ),
        horizontalRuleDecoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.border)),
        ),
        tableHead: TextStyle(color: p.accent, fontWeight: FontWeight.bold),
        tableBody: TextStyle(color: p.text),
        tableBorder: TableBorder.all(
          color: p.border,
          borderRadius: BorderRadius.circular(8),
        ),
        tableCellsPadding: const EdgeInsets.all(8),
      );

  Widget _image(Uri uri, String? title, String? alt, ClicPalette p) {
    final url =
        uri.hasScheme ? uri : Uri.parse(widget.fiche.rawUrl).resolveUri(uri);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: CachedNetworkImage(
          imageUrl: url.toString(),
          fit: BoxFit.contain,
          placeholder: (_, __) => SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator(color: p.accent)),
          ),
          errorWidget: (_, __, ___) => Text(
            alt ?? 'Image indisponible',
            style: TextStyle(color: p.muted),
          ),
        ),
      ),
    );
  }

  Future<void> _onTapLink(BuildContext c, String? href) async {
    final uri = Uri.tryParse(href ?? '');
    if (uri == null) return;

    if (uri.scheme == 'tel') {
      if (uri.hasQuery ||
          uri.hasFragment ||
          !RegExp(r'^\+?[0-9]{2,15}$').hasMatch(uri.path)) {
        return;
      }
      try {
        if (await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
          webOnlyWindowName: '_self',
        )) {
          return;
        }
      } catch (_) {}
      if (!c.mounted) return;
      ScaffoldMessenger.of(c).showSnackBar(
        SnackBar(
          content: Text('Impossible d’ouvrir Téléphone. Numéro : ${uri.path}'),
        ),
      );
      return;
    }

    if (uri.scheme == 'mailto') {
      try {
        if (await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
          webOnlyWindowName: '_self',
        )) {
          return;
        }
      } catch (_) {}
      if (!c.mounted) return;
      ScaffoldMessenger.of(c).showSnackBar(
        SnackBar(content: Text('Impossible d’ouvrir l’e-mail : ${uri.path}')),
      );
      return;
    }

    if (uri.scheme == 'https' || uri.scheme == 'http') {
      try {
        if (await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
          webOnlyWindowName: '_blank',
        )) {
          return;
        }
      } catch (_) {}
      if (!c.mounted) return;
      ScaffoldMessenger.of(c).showSnackBar(
        SnackBar(content: Text('Impossible d’ouvrir le lien : $uri')),
      );
    }
  }

  Widget _md(BuildContext c, String data, ClicPalette p) {
    final chunks = splitWideTables(data);
    if (chunks.length == 1 && !chunks.first.isWideTable) {
      return MarkdownBody(
        data: data,
        styleSheet: _style(p),
        extensionSet: ficheMarkdownExtensionSet(),
        builders: ficheMarkdownBuilders(),
        imageBuilder: (uri, title, alt) => _image(uri, title, alt, p),
        onTapLink: (_, href, __) => _onTapLink(c, href),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: chunks.map((chunk) {
        if (chunk.isWideTable && chunk.table != null) {
          return buildWideTableWidget(
            chunk.table!,
            palette: p,
            onTapLink: (href) => _onTapLink(c, href),
          );
        }
        return MarkdownBody(
          data: chunk.text,
          styleSheet: _style(p),
          extensionSet: ficheMarkdownExtensionSet(),
          builders: ficheMarkdownBuilders(),
          imageBuilder: (uri, title, alt) => _image(uri, title, alt, p),
          onTapLink: (_, href, __) => _onTapLink(c, href),
        );
      }).toList(),
    );
  }

  Widget _markdownContent(BuildContext c, String text, ClicPalette p) {
    final base = Uri.parse(widget.fiche.rawUrl);
    final parts = <Widget>[];
    var cursor = 0;

    for (final m in videoLineRegex.allMatches(text)) {
      final rawVideo = m[1];
      String? url;
      if (rawVideo != null) {
        try {
          final u = Uri.parse(rawVideo);
          url = (u.hasScheme ? u : base.resolveUri(u)).toString();
        } catch (_) {}
      }
      if (url == null) continue;

      final before = text.substring(cursor, m.start);
      if (before.trim().isNotEmpty) {
        parts.add(_md(c, before, p));
      }
      parts.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: VideoBox(key: ValueKey(url), url: url),
        ),
      );
      cursor = m.end;
    }

    final after = text.substring(cursor);
    if (after.trim().isNotEmpty) {
      parts.add(_md(c, after, p));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: parts,
          ),
        ),
      ),
    );
  }

  Future<void> _toggleSpeech(BuildContext c, List<FicheSectionTab> tabs) async {
    if (_tts.isSpeaking.value) {
      await _tts.stop();
      return;
    }
    if (tabs.isEmpty) return;
    final idx = _activeTabIndex.clamp(0, tabs.length - 1);
    final tab = tabs[idx];
    if (tab.isQuiz) {
      ScaffoldMessenger.of(c).showSnackBar(
        const SnackBar(
          content: Text('Ouvrez un onglet texte pour lancer la lecture vocale.'),
        ),
      );
      return;
    }
    final ok = await _tts.speakMarkdown(tab.markdown);
    if (ok) StatsService.recordTtsPlay();
    if (!ok && c.mounted) {
      ScaffoldMessenger.of(c).showSnackBar(
        const SnackBar(
          content: Text('Lecture vocale indisponible sur cet appareil.'),
        ),
      );
    }
  }

  Future<void> _showShareSheet(
    BuildContext context, {
    required String title,
    required String? markdown,
    required String? updatedDate,
    required ClicPalette p,
  }) async {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: p.border),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Partager « $title »',
                style: TextStyle(
                  color: p.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              if (markdown != null)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: p.border),
                  ),
                  tileColor: p.surfaceAlt,
                  leading: Icon(Icons.picture_as_pdf, color: const Color(0xFFDC2626)),
                  title: Text(
                    'Télécharger / partager en PDF',
                    style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Fiche complète prête à imprimer ou envoyer',
                    style: TextStyle(color: p.muted, fontSize: 12),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    try {
                      await shareOrDownloadFichePdf(
                        fiche: widget.fiche,
                        title: title,
                        markdown: markdown,
                        updatedDate: updatedDate,
                      );
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Impossible de générer le PDF : $e')),
                      );
                    }
                  },
                ),
              const SizedBox(height: 8),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: p.border),
                ),
                tileColor: p.surfaceAlt,
                leading: Icon(Icons.link, color: p.accent),
                title: Text(
                  'Copier le lien de la fiche',
                  style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final shareText =
                      'Fiche réflexe Clic30 — $title\n${widget.fiche.githubPageUrl}';
                  await Clipboard.setData(ClipboardData(text: shareText));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Lien de la fiche copié dans le presse-papiers.'),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Prefs.revision,
        builder: (context, _, __) {
          final p = Prefs.palette;
          return FutureBuilder<List<String?>>(
            future: _dataFuture,
            builder: (c, s) {
              final rawBody = (s.hasData && s.data != null) ? s.data![0] : null;
              final displayTitle = (rawBody != null
                      ? extractTitleFromMarkdown(rawBody)
                      : null) ??
                  widget.fiche.title;
              final tabs = rawBody == null
                  ? const <FicheSectionTab>[]
                  : splitFicheIntoTabs(widget.fiche, rawBody);

              final tabContent = () {
                if (s.connectionState != ConnectionState.done) {
                  return Center(
                    child: CircularProgressIndicator(color: p.accent),
                  );
                }
                if (s.hasError || rawBody == null) {
                  return Center(
                    child: TextButton.icon(
                      onPressed: () => setState(() {
                        _dataFuture = Future.wait<String?>([
                          FicheService.loadContent(
                            widget.fiche,
                            forceRefresh: true,
                          ),
                          FicheService.loadDate(
                            widget.fiche,
                            forceRefresh: true,
                          ),
                        ]);
                      }),
                      icon: Icon(Icons.refresh, color: p.text),
                      label: Text(
                        'Fiche indisponible. Réessayer',
                        style: TextStyle(color: p.text),
                      ),
                    ),
                  );
                }

                final date = s.data![1];
                return DefaultTabController(
                  key: ValueKey('${widget.fiche.path}_${tabs.length}'),
                  length: tabs.length,
                  child: Builder(builder: (tabCtx) {
                    return Column(children: [
                      if (tabs.length > 1)
                        Container(
                          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.border),
                          ),
                          child: TabBar(
                            isScrollable: tabs.length > 4,
                            tabAlignment:
                                tabs.length > 4 ? TabAlignment.start : TabAlignment.fill,
                            indicatorSize: TabBarIndicatorSize.tab,
                            dividerColor: Colors.transparent,
                            labelColor: p.onAccent,
                            unselectedLabelColor: p.muted,
                            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                            labelStyle: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                            indicator: BoxDecoration(
                              color: p.accent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.all(4),
                            onTap: (idx) {
                              _activeTabIndex = idx;
                              if (_tts.isSpeaking.value) _tts.stop();
                            },
                            tabs: tabs
                                .map(
                                  (t) => Tab(
                                    height: 38,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(iconForFicheTab(t.label), size: 14),
                                        const SizedBox(width: 3),
                                        Text(
                                          t.label,
                                          maxLines: 1,
                                          softWrap: false,
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      Expanded(
                        child: ValueListenableBuilder<double>(
                          valueListenable: Prefs.textScale,
                          builder: (_, scale, __) => TabBarView(
                            children: tabs.map((t) {
                              if (t.isQuiz && t.quiz != null) {
                                return QuizView(quiz: t.quiz!, palette: p);
                              }
                              return Container(
                                margin: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: p.surface,
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: p.border,
                                    width: p.highContrast ? 2 : 1,
                                  ),
                                ),
                                child: Column(children: [
                                  Expanded(
                                    child: MediaQuery(
                                      data: MediaQuery.of(c).copyWith(
                                        textScaler: TextScaler.linear(scale),
                                      ),
                                      child: _markdownContent(
                                        c,
                                        linkifyPhones(t.markdown),
                                        p,
                                      ),
                                    ),
                                  ),
                                  if (date != null)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        20,
                                        4,
                                        20,
                                        12,
                                      ),
                                      child: Text(
                                        'Mise à jour : $date',
                                        style: TextStyle(
                                          color: p.muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ]),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ]);
                  }),
                );
              }();

              return Scaffold(
                appBar: AppBar(
                  backgroundColor: p.appBarBg,
                  foregroundColor: p.appBarFg,
                  shape: Border(bottom: BorderSide(color: p.navBorder)),
                  titleSpacing: 4,
                  title: Text(
                    displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  actions: [
                    ValueListenableBuilder<bool>(
                      valueListenable: _tts.isSpeaking,
                      builder: (_, speaking, __) => IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: speaking ? 'Arrêter la lecture' : 'Écouter la fiche',
                        icon: Icon(
                          speaking ? Icons.stop_circle : Icons.volume_up,
                          color: speaking ? const Color(0xFFFF5252) : null,
                        ),
                        onPressed: rawBody == null
                            ? null
                            : () => _toggleSpeech(c, tabs),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Partager / PDF',
                      icon: const Icon(Icons.share),
                      onPressed: () => _showShareSheet(
                        c,
                        title: displayTitle,
                        markdown: rawBody,
                        updatedDate: (s.hasData && s.data != null && s.data!.length > 1)
                            ? s.data![1]
                            : null,
                        p: p,
                      ),
                    ),
                    ValueListenableBuilder<Set<String>>(
                      valueListenable: Prefs.favorites,
                      builder: (_, favs, __) => IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Favori',
                        icon: Icon(
                          favs.contains(widget.fiche.path)
                              ? Icons.star
                              : Icons.star_border,
                        ),
                        onPressed: () => Prefs.toggleFav(widget.fiche.path),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Thème & affichage',
                      icon: const Icon(Icons.palette_outlined),
                      onPressed: () => showThemeSheet(context),
                    ),
                  ],
                ),
                body: AppBackground(
                  palette: p,
                  watermark: Icons.description,
                  child: tabContent,
                ),
              );
            },
          );
        },
      );
}
