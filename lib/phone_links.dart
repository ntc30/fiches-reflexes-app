String _digits(String raw) {
  var d = raw.replaceAll(RegExp(r'[\s.\-]'), '');
  if (d.startsWith('0033')) d = '+33${d.substring(4)}';
  return d;
}

final RegExp _phoneRe = RegExp(
  r'(`[^`]*`|!?\[[^\]]*\]\([^)]*\)|<[^>]*>|https?://\S+)'
  r'|(?<![\d+.])((?:\+33|0033|0)[\s.]?[1-9](?:[\s.\-]?\d{2}){4})(?!\d)'
  r'|\b((?:SAMU|SMUR|Police|Gendarmerie|Pompiers|Secours)\b[^\n\d\[\]]{0,12}?)(15|17|18)(?!\d)(?!\s?(?:min|h\b|ans|cm|kg|%|fois|sec|compressions|mm|mg|ml))'
  r'|(?<![\w.,/+\-])(11[24569])(?!\w|[.,]\d)',
);

String linkifyPhones(String md) {
  var inFence = false;
  final out = <String>[];
  for (final line in md.split('\n')) {
    if (line.trimLeft().startsWith('```')) {
      inFence = !inFence;
      out.add(line);
      continue;
    }
    if (inFence) {
      out.add(line);
      continue;
    }
    out.add(line.replaceAllMapped(_phoneRe, (m) {
      if (m[1] != null) return m[0]!;
      if (m[2] != null) return '[${m[2]}](tel:${_digits(m[2]!)})';
      if (m[3] != null) return '${m[3]}[${m[4]}](tel:${m[4]})';
      return '[${m[5]}](tel:${m[5]})';
    }));
  }
  return out.join('\n');
}
