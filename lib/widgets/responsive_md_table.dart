import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../theme.dart';

class _MdTableBlock {
  final List<String> headers;
  final List<List<String>> rows;
  const _MdTableBlock(this.headers, this.rows);
}

List<String> _splitRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return trimmed.split('|').map((c) => c.trim()).toList();
}

String _cleanCell(String raw) => raw
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
    .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]+\)'), (m) => m[1] ?? '')
    .replaceAll(RegExp(r'\*\*|__'), '')
    .replaceAll(RegExp(r'(?<!\*)\*(?!\*)'), '')
    .trim();

bool _isSeparatorRow(String line) =>
    RegExp(r'^\|?\s*:?-+:?\s*(\|\s*:?-+:?\s*)+\|?$').hasMatch(line.trim());

/// Splits Markdown into alternating prose chunks and wide tables (>= 3 columns)
/// so wide tables render with readable horizontal scrolling on mobile phones.
List<({bool isWideTable, String text, _MdTableBlock? table})> splitWideTables(
  String markdown,
) {
  final lines = markdown.split('\n');
  final result = <({bool isWideTable, String text, _MdTableBlock? table})>[];
  final buffer = <String>[];

  void flushText() {
    if (buffer.isEmpty) return;
    final t = buffer.join('\n');
    buffer.clear();
    if (t.trim().isNotEmpty) {
      result.add((isWideTable: false, text: t, table: null));
    }
  }

  var i = 0;
  var inFence = false;
  while (i < lines.length) {
    final line = lines[i];
    if (line.trimLeft().startsWith('```')) {
      inFence = !inFence;
      buffer.add(line);
      i++;
      continue;
    }

    if (!inFence &&
        line.contains('|') &&
        i + 1 < lines.length &&
        _isSeparatorRow(lines[i + 1])) {
      final headers = _splitRow(line);
      if (headers.length >= 3) {
        flushText();
        i += 2; // Skip header + separator
        final rows = <List<String>>[];
        while (i < lines.length && lines[i].trim().contains('|')) {
          final rLine = lines[i].trim();
          if (rLine.isEmpty) break;
          final cells = _splitRow(rLine);
          while (cells.length < headers.length) {
            cells.add('');
          }
          rows.add(cells.take(headers.length).toList());
          i++;
        }
        result.add((
          isWideTable: true,
          text: '',
          table: _MdTableBlock(headers, rows),
        ));
        continue;
      }
    }

    buffer.add(line);
    i++;
  }
  flushText();
  return result;
}

double _estimateColumnWidth(String header, List<List<String>> rows, int colIdx) {
  var maxLen = _cleanCell(header).length;
  for (final r in rows) {
    final len = _cleanCell(r[colIdx]).length;
    if (len > maxLen) maxLen = len;
  }
  if (maxLen <= 10) return 96;
  if (maxLen <= 20) return 130;
  if (maxLen <= 40) return 168;
  return 210;
}

class ResponsiveMdTable extends StatelessWidget {
  final List<String> headers;
  final List<List<String>> rows;
  final ClicPalette palette;
  final void Function(String? href)? onTapLink;

  const ResponsiveMdTable({
    super.key,
    required this.headers,
    required this.rows,
    required this.palette,
    this.onTapLink,
  });

  Widget _buildCellContent(String raw, {required bool isHeader}) {
    final p = palette;
    final clean = _cleanCell(raw);
    final linkMatch = RegExp(r'\[([^\]]+)\]\(([^)]+)\)').firstMatch(raw);
    final isBold = isHeader || raw.trim().startsWith('**');
    final textStyle = TextStyle(
      color: isHeader
          ? p.accent
          : (linkMatch != null
              ? p.accent
              : (isBold ? p.accent : p.text)),
      fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
      fontSize: isHeader ? 13.5 : 13.5,
      height: 1.35,
      decoration: linkMatch != null ? TextDecoration.underline : null,
      decorationColor: p.accent,
    );

    if (linkMatch != null && onTapLink != null) {
      final href = linkMatch.group(2);
      return GestureDetector(
        onTap: () => onTapLink!(href),
        child: Text(clean, style: textStyle),
      );
    }
    return Text(clean, style: textStyle);
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final colWidths = <int, TableColumnWidth>{
      for (var c = 0; c < headers.length; c++)
        c: FixedColumnWidth(_estimateColumnWidth(headers[c], rows, c)),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.swipe_left, size: 14, color: p.muted),
            const SizedBox(width: 5),
            Text(
              'Faites défiler le tableau horizontalement',
              style: TextStyle(
                color: p.muted,
                fontSize: 11.5,
                fontStyle: FontStyle.italic,
              ),
            ),
          ]),
          const SizedBox(height: 6),
          ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
              },
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Table(
                  columnWidths: colWidths,
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  border: TableBorder.all(color: p.border, width: 1),
                  children: [
                    TableRow(
                      decoration: BoxDecoration(color: p.surfaceAlt),
                      children: headers
                          .map((h) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                child: _buildCellContent(h, isHeader: true),
                              ))
                          .toList(),
                    ),
                    ...rows.asMap().entries.map((entry) {
                      final odd = entry.key.isOdd;
                      return TableRow(
                        decoration: BoxDecoration(
                          color: odd
                              ? p.surfaceAlt.withValues(alpha: 0.45)
                              : p.surface,
                        ),
                        children: entry.value
                            .map((cell) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  child: _buildCellContent(cell, isHeader: false),
                                ))
                            .toList(),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Builds a [ResponsiveMdTable] directly from a parsed block returned by
/// [splitWideTables].
Widget buildWideTableWidget(
  Object block, {
  required ClicPalette palette,
  void Function(String? href)? onTapLink,
}) {
  final b = block as _MdTableBlock;
  return ResponsiveMdTable(
    headers: b.headers,
    rows: b.rows,
    palette: palette,
    onTapLink: onTapLink,
  );
}
