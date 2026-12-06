import 'package:highlight/highlight.dart' as syntax;
import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';

class ChatCode extends StatelessWidget {
  const ChatCode({
    super.key,
    required this.source,
    required this.language,
    required this.colors,
  });

  final String source;
  final String? language;
  final ChatColors colors;

  static const _aliases = {
    'sh': 'bash',
    'shell': 'bash',
    'zsh': 'bash',
    'pwsh': 'powershell',
    'cmd': 'dos',
    'bat': 'dos',
    'svg': 'xml',
    'graphviz': 'dot',
    'puml': 'plantuml',
    'uml': 'plantuml',
  };

  static final _highlighter = syntax.highlight
    ..registerLanguage(
      'dot',
      syntax.Mode(
        keywords: 'strict graph digraph subgraph node edge rankdir',
        contains: [
          syntax.Mode(
            className: 'string',
            begin: '"',
            end: '"',
            contains: [syntax.Mode(begin: r'\\.')],
          ),
          syntax.Mode(className: 'comment', begin: r'//|#', end: r'$'),
          syntax.Mode(className: 'comment', begin: r'/\*', end: r'\*/'),
          syntax.Mode(className: 'number', begin: r'\b\d+(?:\.\d+)?'),
        ],
      ),
    )
    ..registerLanguage(
      'plantuml',
      syntax.Mode(
        keywords: 'participant actor as activate deactivate alt else end loop',
        contains: [
          syntax.Mode(className: 'meta', begin: r'^@\w+'),
          syntax.Mode(className: 'comment', begin: r"^\s*'", end: r'$'),
          syntax.Mode(className: 'string', begin: '"', end: '"'),
          syntax.Mode(className: 'string', begin: ':', end: r'$'),
        ],
      ),
    );

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final green = dark ? const Color(0xFF9BD4BE) : const Color(0xFF26745F);
    final blue = dark ? const Color(0xFFB8C6FF) : BrandColors.primary;
    final red = dark ? BrandColors.darkDanger : BrandColors.danger;
    final style = ChatTypography.caption.copyWith(
      fontFamily: BrandTypography.monospace,
      color: colors.ink,
    );
    final grammar = _aliases[language] ?? language;
    if (grammar == null || source.length > 20000) {
      return SelectableText(source, style: style);
    }

    Color? color(String? token) => switch (token) {
      'keyword' || 'built_in' || 'type' || 'name' || 'title' => blue,
      'string' || 'regexp' || 'addition' => green,
      'number' || 'literal' || 'symbol' || 'deletion' => red,
      'comment' || 'meta' => colors.muted,
      'attribute' ||
      'attr' ||
      'variable' => dark ? const Color(0xFFCBC0F0) : const Color(0xFF615080),
      _ => null,
    };

    TextSpan span(syntax.Node node) => TextSpan(
      text: node.value,
      style: TextStyle(color: color(node.className)),
      children: node.children?.map(span).toList(),
    );

    if (grammar == 'diff') {
      final lines = source.split('\n');
      return SelectableText.rich(
        TextSpan(
          children: [
            for (var i = 0; i < lines.length; i++)
              TextSpan(
                text: i < lines.length - 1 ? '${lines[i]}\n' : lines[i],
                style: TextStyle(
                  color: switch (lines[i]) {
                    final line when line.startsWith('+') => green,
                    final line when line.startsWith('-') => red,
                    _ => null,
                  },
                ),
              ),
          ],
        ),
        style: style,
      );
    }

    try {
      final nodes = _highlighter.parse(source, language: grammar).nodes;
      if (nodes != null) {
        final highlighted = TextSpan(children: nodes.map(span).toList());
        if (highlighted.toPlainText() == source &&
            nodes.any(
              (node) => node.className != null || node.children != null,
            )) {
          return SelectableText.rich(highlighted, style: style);
        }
      }
    } catch (_) {
      // A grammar failure must leave the original code readable.
    }
    return SelectableText(source, style: style);
  }
}
