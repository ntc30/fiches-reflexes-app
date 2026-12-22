import 'package:fiches_reflexes/widgets/markdown_br.dart';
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
}
