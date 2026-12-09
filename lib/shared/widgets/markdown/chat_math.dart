import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';

class ChatInlineMathSyntax extends md.InlineSyntax {
  static final _mathIndicator = RegExp(r'[\\^_{}=+*/<>-]');
  static final _shellPath = RegExp(r'^[A-Z_][A-Z0-9_]*/');

  ChatInlineMathSyntax()
    : super(
        r'(?<!\$)\$(?![\s$])((?:\\[^\r\n]|[^\\$\r\n])+?)(?<!\s)\$(?![\d$])',
        startCharacter: 36,
      );

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final formula = match[1]!;
    // Require LaTeX syntax or an operator. Leave shell paths and command
    // separators as text, even when a later dollar looks like a closing one.
    if (!_mathIndicator.hasMatch(formula) ||
        _shellPath.hasMatch(formula) ||
        formula.contains(';')) {
      parser.advanceBy(1);
      return false;
    }
    parser.addNode(
      md.Element.text('chat-inline-math', formula)
        ..attributes['original'] = match[0]!,
    );
    return true;
  }
}

class ChatDisplayMathSyntax extends md.BlockSyntax {
  const ChatDisplayMathSyntax();

  @override
  RegExp get pattern => RegExp(r'^ {0,3}\$\$(?!\$)');

  static final _end = RegExp(r'(?<!\\)\$\$[ \t]*$');

  List<String>? _formulaLines(md.BlockParser parser) {
    final lines = [parser.current.content];
    if (_end.hasMatch(lines.first.replaceFirst(pattern, ''))) return lines;
    for (var offset = 1; ; offset++) {
      final line = parser.peek(offset);
      if (line == null) return null;
      lines.add(line.content);
      if (_end.hasMatch(line.content)) return lines;
    }
  }

  @override
  bool canParse(md.BlockParser parser) =>
      super.canParse(parser) && _formulaLines(parser) != null;

  @override
  md.Node parse(md.BlockParser parser) {
    final lines = _formulaLines(parser)!;
    for (final _ in lines) {
      parser.advance();
    }
    final original = lines.join('\n');
    final formula = original.replaceFirst(pattern, '').replaceFirst(_end, '');
    return md.Element.text('chat-display-math', formula.trim())
      ..attributes['original'] = original;
  }
}

class ChatMathBuilder extends MarkdownElementBuilder {
  ChatMathBuilder(this.style, {required this.display});

  final TextStyle style;
  final bool display;

  @override
  bool isBlockElement() => display;

  @override
  Widget visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) => ChatMath(
    formula: element.textContent,
    original: element.attributes['original']!,
    style: (preferredStyle ?? parentStyle ?? style).copyWith(
      color: style.color,
    ),
    display: display,
  );
}

class ChatMath extends StatelessWidget {
  const ChatMath({
    super.key,
    required this.formula,
    required this.original,
    required this.style,
    required this.display,
  });

  final String formula;
  final String original;
  final TextStyle style;
  final bool display;

  @override
  Widget build(BuildContext context) {
    final math = Math.tex(
      formula,
      mathStyle: display ? MathStyle.display : MathStyle.text,
      textStyle: style,
      onErrorFallback: (_) => Text(original, style: style),
    );
    if (!display) return math;
    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: math,
      ),
    );
  }
}
