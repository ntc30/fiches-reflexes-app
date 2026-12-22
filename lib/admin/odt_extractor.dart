import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';

String _decodeXmlEntities(String input) => input
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&#160;', ' ')
    .replaceAllMapped(
      RegExp(r'&#(\d+);'),
      (m) => String.fromCharCode(int.parse(m[1]!)),
    )
    .replaceAllMapped(
      RegExp(r'&#x([0-9a-fA-F]+);'),
      (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)),
    );

/// Extracts plain text from a LibreOffice `.odt` file (ZIP with `content.xml`).
String extractTextFromOdtBytes(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final contentFile = archive.findFile('content.xml');
  if (contentFile == null) {
    throw const FormatException('Fichier ODT invalide : content.xml introuvable.');
  }
  final xml = utf8.decode(contentFile.content as List<int>, allowMalformed: true);

  // Convert structural tags into readable line breaks before stripping markup.
  var text = xml
      .replaceAll(RegExp(r'<text:line-break\s*/>'), '\n')
      .replaceAll(RegExp(r'<text:tab\s*/>'), '\t')
      .replaceAll(RegExp(r'<text:s(?:\s+text:c="(\d+)")?\s*/>'), ' ')
      .replaceAll(RegExp(r'</text:h>'), '\n\n')
      .replaceAll(RegExp(r'</text:p>'), '\n')
      .replaceAll(RegExp(r'<text:list-item[^>]*>'), '\n- ')
      .replaceAll(RegExp(r'</table:table-cell>'), ' | ')
      .replaceAll(RegExp(r'</table:table-row>'), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '');

  text = _decodeXmlEntities(text);
  // Collapse excessive blank lines & spaces.
  text = text
      .split('\n')
      .map((l) => l.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
      .join('\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  if (text.isEmpty) {
    throw const FormatException('Aucun texte exploitable trouvé dans ce fichier ODT.');
  }
  return text;
}

/// Extracts text from `.odt`, `.txt`, or `.md` uploaded bytes.
String extractTextFromDocument({
  required String filename,
  required Uint8List bytes,
}) {
  final lower = filename.toLowerCase();
  if (lower.endsWith('.odt')) {
    return extractTextFromOdtBytes(bytes);
  }
  return utf8.decode(bytes, allowMalformed: true).trim();
}
