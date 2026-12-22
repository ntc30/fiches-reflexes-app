import 'package:fiches_reflexes/theme.dart';
import 'package:fiches_reflexes/widgets/markdown_br.dart';
import 'package:fiches_reflexes/widgets/responsive_md_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders <br> inside Markdown table cells without literal tags', (tester) async {
    const sample = '''
| Structure | Coordonnées |
|---|---|
| **CSAPA Nîmes** | 60 rue André Siegfried<br>[04 66 29 25 13](tel:0466292513)<br>csapa@example.org |
''';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkdownBody(
            data: sample,
            extensionSet: ficheMarkdownExtensionSet(),
            builders: ficheMarkdownBuilders(),
          ),
        ),
      ),
    );
    expect(find.textContaining('<br>'), findsNothing);
    expect(find.textContaining('60 rue André Siegfried'), findsOneWidget);
    expect(find.textContaining('04 66 29 25 13'), findsOneWidget);
    expect(find.textContaining('csapa@example.org'), findsOneWidget);
  });

  testWidgets('wide 6-column table renders in horizontal SingleChildScrollView', (tester) async {
    const md = '''
Intro text.

| Poste | Missions | Diplôme requis | Recrutement | Âge | Rémunération |
|---|---|---|---|---|---|
| **Officier de gendarmerie** | Commander et diriger | Master II | Sur concours | 18 à 27 ans | 2 730 € net |

Outro text.
''';
    final chunks = splitWideTables(md);
    expect(chunks.length, 3);
    expect(chunks[1].isWideTable, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: buildWideTableWidget(
            chunks[1].table!,
            palette: ClicPalette.of(
              style: AppThemeStyle.light,
              winter: false,
              highContrast: false,
            ),
          ),
        ),
      ),
    );
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('Officier de gendarmerie'), findsOneWidget);
    expect(find.text('Rémunération'), findsOneWidget);
  });
}
