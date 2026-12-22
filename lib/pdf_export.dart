import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'fiche_service.dart';

/// Cleans Markdown inline syntax and removes emojis/characters unsupported by
/// built-in Helvetica PDF fonts so no missing-glyph boxes appear.
String _pdfClean(String input) {
  var s = input
      // Convert links [label](url) to label (keep http/https readable if needed)
      .replaceAllMapped(RegExp(r'\[([^\]]+)\]\(([^)]+)\)'), (m) {
        final label = (m[1] ?? '').trim();
        return label;
      })
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'[*_`~]'), '')
      .replaceAll('\u2019', "'")
      .replaceAll('\u2018', "'")
      .replaceAll('\u201C', '"')
      .replaceAll('\u201D', '"')
      .replaceAll('\u2013', '-')
      .replaceAll('\u2014', '-')
      .replaceAll('\u2026', '...')
      .replaceAll('\u00A0', ' ')
      .replaceAll('\u202F', ' ')
      .replaceAll('•', '-')
      .replaceAll('·', '-');

  // Remove emojis and symbols outside Latin-1 / basic ASCII punctuation.
  final buf = StringBuffer();
  for (final rune in s.runes) {
    if (rune == 0x0A || rune == 0x09 || (rune >= 0x20 && rune <= 0xFF)) {
      buf.writeCharCode(rune);
    }
  }
  return buf
      .toString()
      .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
      .replaceAll(RegExp(r' ?\n ?'), '\n')
      .trim();
}

/// Generates a branded A4 Clic30 PDF document from a Markdown fiche.
Future<Uint8List> buildFichePdfBytes({
  required Fiche fiche,
  required String title,
  required String markdown,
  String? updatedDate,
}) async {
  final doc = pw.Document(
    title: 'Clic30 - $title',
    author: 'MPF30 - Gendarmerie nationale',
    subject: 'Fiche réflexe prévention jeunesse',
  );

  final primary = PdfColor.fromHex('#0B3B8C');
  final accent = PdfColor.fromHex('#DC2626');
  final softBg = PdfColor.fromHex('#EFF6FF');
  final border = PdfColor.fromHex('#CBD5E1');
  final textDark = PdfColor.fromHex('#0F172A');
  final textMuted = PdfColor.fromHex('#475569');

  final widgets = <pw.Widget>[];
  final lines = markdown.split('\n');
  var i = 0;

  while (i < lines.length) {
    final raw = lines[i].trim();
    if (raw.isEmpty) {
      i++;
      continue;
    }

    // Horizontal rule
    if (RegExp(r'^-{3,}$').hasMatch(raw)) {
      widgets.add(pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 6),
        child: pw.Divider(color: border, thickness: 0.7),
      ));
      i++;
      continue;
    }

    // Video line
    if (videoLineRegex.hasMatch(raw)) {
      widgets.add(pw.Container(
        margin: const pw.EdgeInsets.symmetric(vertical: 6),
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: softBg,
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(color: border),
        ),
        child: pw.Text(
          'Video de sensibilisation disponible dans l\'application Clic30.',
          style: pw.TextStyle(
            fontSize: 10,
            color: primary,
            fontStyle: pw.FontStyle.italic,
          ),
        ),
      ));
      i++;
      continue;
    }

    // Markdown table
    if (raw.startsWith('|') && raw.contains('|')) {
      final rows = <List<String>>[];
      while (i < lines.length && lines[i].trim().startsWith('|')) {
        final line = lines[i].trim();
        i++;
        if (RegExp(r'^\|[\s|:\-]+\|$').hasMatch(line)) continue;
        final cells = line
            .split('|')
            .skip(1)
            .toList();
        if (cells.isNotEmpty && cells.last.trim().isEmpty) cells.removeLast();
        rows.add(cells.map((c) => _pdfClean(c)).toList());
      }
      if (rows.isNotEmpty) {
        final headers = rows.first;
        final data = rows.length > 1 ? rows.sublist(1) : <List<String>>[];
        widgets.add(pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 6),
          child: pw.TableHelper.fromTextArray(
            headers: headers,
            data: data,
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
              fontSize: 10,
            ),
            headerDecoration: pw.BoxDecoration(color: primary),
            cellStyle: pw.TextStyle(fontSize: 9.5, color: textDark),
            cellAlignment: pw.Alignment.centerLeft,
            cellPadding: const pw.EdgeInsets.all(6),
            border: pw.TableBorder.all(color: border, width: 0.6),
            oddRowDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#F8FAFC')),
          ),
        ));
      }
      continue;
    }

    // H1
    if (raw.startsWith('# ')) {
      final txt = _pdfClean(raw.substring(2));
      widgets.add(pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Text(
          txt,
          style: pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
            color: primary,
          ),
        ),
      ));
      i++;
      continue;
    }

    // H2
    if (raw.startsWith('## ')) {
      final txt = _pdfClean(raw.substring(3));
      widgets.add(pw.Container(
        margin: const pw.EdgeInsets.only(top: 10, bottom: 5),
        padding: const pw.EdgeInsets.only(bottom: 3),
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: primary, width: 1.2)),
        ),
        child: pw.Text(
          txt,
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
            color: primary,
          ),
        ),
      ));
      i++;
      continue;
    }

    // H3
    if (raw.startsWith('### ')) {
      final txt = _pdfClean(raw.substring(4));
      widgets.add(pw.Padding(
        padding: const pw.EdgeInsets.only(top: 6, bottom: 3),
        child: pw.Text(
          txt,
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: textDark,
          ),
        ),
      ));
      i++;
      continue;
    }

    // Blockquote
    if (raw.startsWith('>')) {
      final txt = _pdfClean(raw.replaceFirst(RegExp(r'^>+\s*'), ''));
      if (txt.isNotEmpty) {
        widgets.add(pw.Container(
          margin: const pw.EdgeInsets.symmetric(vertical: 6),
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: softBg,
            border: pw.Border(left: pw.BorderSide(color: primary, width: 3)),
          ),
          child: pw.Text(
            txt,
            style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
              color: textDark,
            ),
          ),
        ));
      }
      i++;
      continue;
    }

    // Bullet item
    if (raw.startsWith('- ') || raw.startsWith('* ')) {
      final txt = _pdfClean(raw.substring(2));
      if (txt.isNotEmpty) {
        widgets.add(pw.Padding(
          padding: const pw.EdgeInsets.only(left: 10, bottom: 3),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                '-  ',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: primary,
                ),
              ),
              pw.Expanded(
                child: pw.Text(
                  txt,
                  style: pw.TextStyle(fontSize: 10, color: textDark, lineSpacing: 2),
                ),
              ),
            ],
          ),
        ));
      }
      i++;
      continue;
    }

    // Regular paragraph
    final txt = _pdfClean(raw);
    if (txt.isNotEmpty) {
      widgets.add(pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 5),
        child: pw.Text(
          txt,
          style: pw.TextStyle(fontSize: 10, color: textDark, lineSpacing: 2),
        ),
      ));
    }
    i++;
  }

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 28),
      header: (_) => pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 14),
        padding: const pw.EdgeInsets.only(bottom: 8),
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: border, width: 1)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Row(children: [
              pw.Text(
                'CLIC',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: primary,
                ),
              ),
              pw.Text(
                '30',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: accent,
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Text(
                'Prevention jeunesse - Gendarmerie nationale - MPF30',
                style: pw.TextStyle(fontSize: 8.5, color: textMuted),
              ),
            ]),
            if (updatedDate != null)
              pw.Text(
                'MAJ : $updatedDate',
                style: pw.TextStyle(fontSize: 8.5, color: textMuted),
              ),
          ],
        ),
      ),
      footer: (ctx) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 10),
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: border, width: 0.6)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Urgences : 17 | 114 (SMS) | 119 | 3018 | 3114 | 3919 | 3928',
              style: pw.TextStyle(fontSize: 8, color: textMuted),
            ),
            pw.Text(
              'Page ${ctx.pageNumber} / ${ctx.pagesCount}',
              style: pw.TextStyle(fontSize: 8, color: textMuted),
            ),
          ],
        ),
      ),
      build: (_) => widgets,
    ),
  );

  return doc.save();
}

/// Triggers native share sheet (Android/iOS) or direct PDF download (Web).
Future<void> shareOrDownloadFichePdf({
  required Fiche fiche,
  required String title,
  required String markdown,
  String? updatedDate,
}) async {
  final bytes = await buildFichePdfBytes(
    fiche: fiche,
    title: title,
    markdown: markdown,
    updatedDate: updatedDate,
  );
  await Printing.sharePdf(
    bytes: bytes,
    filename: 'Clic30-${fiche.stem}.pdf',
  );
}
