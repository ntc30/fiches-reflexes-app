import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;

/// Inline syntax that converts HTML `<br>` / `<br/>` tags into a `br` element
/// inside paragraphs and Markdown table cells without breaking row parsing.
class HtmlBrInlineSyntax extends md.InlineSyntax {
  HtmlBrInlineSyntax() : super(r'<br\s*/?>', caseSensitive: false);

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(md.Element.empty('br'));
    return true;
  }
}

class HtmlBrBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) =>
      const SizedBox(width: double.infinity, height: 0);
}

md.ExtensionSet ficheMarkdownExtensionSet() => md.ExtensionSet(
      md.ExtensionSet.gitHubFlavored.blockSyntaxes,
      [
        HtmlBrInlineSyntax(),
        ...md.ExtensionSet.gitHubFlavored.inlineSyntaxes,
      ],
    );

Map<String, MarkdownElementBuilder> ficheMarkdownBuilders() => {
      'br': HtmlBrBuilder(),
    };
