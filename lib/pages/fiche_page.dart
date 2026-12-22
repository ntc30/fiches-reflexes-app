import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../fiche_service.dart';
import '../phone_links.dart';
import '../prefs.dart';
import '../widgets/app_background.dart';
import '../widgets/markdown_br.dart';
import '../widgets/video_box.dart';

class FichePage extends StatefulWidget {
  final Fiche fiche;
  const FichePage(this.fiche, {super.key});

  @override
  State<FichePage> createState() => _FichePageState();
}

class _FichePageState extends State<FichePage> {
  late Future<List<String?>> _dataFuture = Future.wait<String?>([
    FicheService.loadContent(widget.fiche),
    FicheService.loadDate(widget.fiche),
  ]);

  MarkdownStyleSheet _style(bool hc) {
    final accent = hc ? Colors.amberAccent : sky;
    return MarkdownStyleSheet(
      h1: TextStyle(color: accent, fontSize: 28, fontWeight: FontWeight.w800),
      h2: const TextStyle(
        color: Colors.white,
        fontSize: 22,
        fontWeight: FontWeight.bold,
      ),
      h3: TextStyle(color: accent, fontSize: 18, fontWeight: FontWeight.bold),
      p: const TextStyle(color: Colors.white, fontSize: 16, height: 1.5),
      listBullet: TextStyle(
        color: accent,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
      strong: TextStyle(color: accent, fontWeight: FontWeight.bold),
      em: TextStyle(
        color: hc ? Colors.white : Colors.white70,
        fontStyle: FontStyle.italic,
      ),
      a: TextStyle(
        color: accent,
        decoration: TextDecoration.underline,
        decorationColor: accent,
      ),
      blockquote: const TextStyle(color: Colors.white),
      blockquotePadding: const EdgeInsets.all(12),
      blockquoteDecoration: BoxDecoration(
        color: hc ? const Color(0xFF1A1A1A) : sky.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: accent, width: 4)),
      ),
      code: TextStyle(color: accent, backgroundColor: Colors.black26),
      codeblockDecoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(12),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: accent.withValues(alpha: 0.5))),
      ),
      tableHead: TextStyle(color: accent, fontWeight: FontWeight.bold),
      tableBody: const TextStyle(color: Colors.white),
      tableBorder: TableBorder.all(
        color: hc ? Colors.white70 : sky.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(8),
      ),
      tableCellsPadding: const EdgeInsets.all(8),
    );
  }

  Widget _image(Uri uri, String? title, String? alt) {
    final url =
        uri.hasScheme ? uri : Uri.parse(widget.fiche.rawUrl).resolveUri(uri);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: CachedNetworkImage(
          imageUrl: url.toString(),
          fit: BoxFit.contain,
          placeholder: (_, __) => const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator(color: sky)),
          ),
          errorWidget: (_, __, ___) => Text(
            alt ?? 'Image indisponible',
            style: const TextStyle(color: Colors.white54),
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
        SnackBar(
          content: Text('Impossible d’ouvrir l’e-mail : ${uri.path}'),
        ),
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

  Widget _md(BuildContext c, String data, bool hc) => MarkdownBody(
        data: data,
        styleSheet: _style(hc),
        extensionSet: ficheMarkdownExtensionSet(),
        builders: ficheMarkdownBuilders(),
        imageBuilder: _image,
        onTapLink: (_, href, __) => _onTapLink(c, href),
      );

  Widget _content(BuildContext c, String text, bool hc) {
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
        parts.add(_md(c, before, hc));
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
      parts.add(_md(c, after, hc));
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

  Future<void> _copyShareLink(BuildContext context, String title) async {
    final shareText = 'Fiche réflexe Clic30 — $title\n${widget.fiche.githubPageUrl}';
    await Clipboard.setData(ClipboardData(text: shareText));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Lien de la fiche copié dans le presse-papiers.')),
    );
  }

  void _settings(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: navy,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Taille du texte',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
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
                activeThumbColor: sky,
                title: const Text(
                  'Contraste élevé',
                  style: TextStyle(color: Colors.white),
                ),
                value: v,
                onChanged: Prefs.setContrast,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: Prefs.contrast,
        builder: (context, hc, _) => FutureBuilder<List<String?>>(
          future: _dataFuture,
          builder: (c, s) {
            final rawBody = (s.hasData && s.data != null) ? s.data![0] : null;
            final displayTitle = (rawBody != null
                    ? extractTitleFromMarkdown(rawBody)
                    : null) ??
                widget.fiche.title;

            return Scaffold(
              appBar: AppBar(
                backgroundColor: hc ? Colors.black : navy,
                title: Text(displayTitle),
                actions: [
                  IconButton(
                    tooltip: 'Partager',
                    icon: const Icon(Icons.share),
                    onPressed: () => _copyShareLink(c, displayTitle),
                  ),
                  ValueListenableBuilder<Set<String>>(
                    valueListenable: Prefs.favorites,
                    builder: (_, favs, __) => IconButton(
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
                    tooltip: 'Affichage',
                    icon: const Icon(Icons.text_fields),
                    onPressed: () => _settings(context),
                  ),
                ],
              ),
              body: AppBackground(
                watermark: Icons.description,
                highContrast: hc,
                child: () {
                  if (s.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(color: sky),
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
                        icon: const Icon(Icons.refresh, color: Colors.white),
                        label: const Text(
                          'Fiche indisponible. Réessayer',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    );
                  }
                  final content = linkifyPhones(rawBody);
                  final date = s.data![1];
                  return ValueListenableBuilder<double>(
                    valueListenable: Prefs.textScale,
                    builder: (_, scale, __) => Container(
                      margin: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: hc
                            ? Colors.black
                            : Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: hc
                              ? Colors.white
                              : sky.withValues(alpha: 0.6),
                          width: hc ? 2 : 1,
                        ),
                      ),
                      child: Column(children: [
                        Expanded(
                          child: MediaQuery(
                            data: MediaQuery.of(c).copyWith(
                              textScaler: TextScaler.linear(scale),
                            ),
                            child: _content(c, content, hc),
                          ),
                        ),
                        if (date != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                            child: Text(
                              'Mise à jour : $date',
                              style: TextStyle(
                                color: hc ? Colors.white70 : Colors.white60,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ]),
                    ),
                  );
                }(),
              ),
            );
          },
        ),
      );
}
