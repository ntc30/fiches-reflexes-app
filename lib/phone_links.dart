String _digits(String raw) {
  var d = raw.replaceAll(RegExp(r'[\s.\-]'), '');
  if (d.startsWith('0033')) d = '+33${d.substring(4)}';
  return d;
}

final RegExp _phoneRe = RegExp(
  // Group 1: already-formatted Markdown code, links, HTML tags, or URLs (skip)
  r'(`[^`]*`|!?\[[^\]]*\]\([^)]*\)|<[^>]*>|https?://\S+)'
  // Group 2: French phone numbers (0X XX XX XX XX, +33..., 0033...)
  r'|(?<![\d+.])((?:\+33|0033|0)[\s.]?[1-9](?:[\s.\-]?\d{2}){4})(?!\d)'
  // Group 3+4: contextual 15/17/18 emergency numbers
  r'|\b((?:SAMU|SMUR|Police|Gendarmerie|Pompiers|Secours)\b[^\n\d\[\]]{0,12}?)(15|17|18)(?!\d)(?!\s?(?:min|h\b|ans|cm|kg|%|fois|sec|compressions|mm|mg|ml))'
  // Group 5: short national numbers (3 digits & 4 digits used in prevention)
  r'|(?<![\w.,/+\-])(11[24569]|3018|3020|3114|3919|3928)(?!\w|[.,]\d)'
  // Group 6: raw email addresses
  r'|(?<![\w./+\-])([A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,})(?!\w)',
);

/// Converts raw French phone numbers, short emergency numbers, and emails into
/// clickable Markdown links (`tel:` / `mailto:`), while leaving code fences,
/// inline code, existing Markdown links, HTML tags, and URLs untouched.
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
      if (m[5] != null) return '[${m[5]}](tel:${m[5]})';
      final email = m[6]!;
      return '[$email](mailto:$email)';
    }));
  }
  return out.join('\n');
}
