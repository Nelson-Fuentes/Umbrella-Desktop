import 'dart:async';

// The Markdown and Mermaid packages take Flutter's legacy ThemeData.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as native;
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/icon_action.dart';
import '../../../../../shared/widgets/notice.dart';
import '../../../../../shared/widgets/screen_header.dart';
import '../../../../../shared/widgets/surface_card.dart';
import 'chat_code.dart';
import 'chat_diagram.dart';
import 'chat_external_diagram.dart';
import 'chat_math.dart';
import 'chat_svg.dart';

class ChatMarkdown extends StatelessWidget {
  const ChatMarkdown({
    super.key,
    required this.text,
    required this.colors,
    this.onTerminal,
    this.diagramExecutor,
    this.preview = false,
    this.imageBuilder,
  });

  final ChatDiagramExecutor? diagramExecutor;
  final bool preview;
  final MarkdownImageBuilder? imageBuilder;
  final String text;
  final ChatColors colors;
  final ValueChanged<String>? onTerminal;

  @override
  Widget build(BuildContext context) {
    final body = ChatTypography.transcript.copyWith(color: colors.ink);
    final theme = native.ThemeData(
      colorScheme:
          native.ColorScheme.fromSeed(
            seedColor: colors.button,
            brightness: Theme.of(context).brightness,
          ).copyWith(
            primary: colors.button,
            surface: colors.card,
            onSurface: colors.ink,
            onSurfaceVariant: colors.muted,
            outline: colors.line,
            onPrimary: colors.white,
            primaryContainer: colors.selected,
            onPrimaryContainer: colors.ink,
            secondary: colors.badge,
            onSecondary: colors.white,
            secondaryContainer: colors.soft,
            onSecondaryContainer: colors.ink,
            tertiary: colors.button,
            onTertiary: colors.white,
            tertiaryContainer: colors.card,
            onTertiaryContainer: colors.ink,
            error: colors.danger,
            onError: BrandColors.text,
            errorContainer: colors.warning,
            onErrorContainer: colors.ink,
            surfaceContainerHigh: colors.soft,
            surfaceContainerHighest: colors.selected,
            surfaceContainer: colors.card,
            surfaceContainerLow: colors.background,
          ),
      fontFamily: 'Inter',
      textTheme: native.TextTheme(
        bodyMedium: body,
        bodyLarge: body.copyWith(fontWeight: FontWeight.w600),
        headlineSmall: BrandTypography.loginTitle.copyWith(color: colors.ink),
        titleLarge: BrandTypography.sectionTitle.copyWith(color: colors.ink),
        titleMedium: ChatTypography.emphasized.copyWith(color: colors.ink),
      ),
    );
    return native.Theme(
      data: theme,
      child: MarkdownBody(
        data: text,
        selectable: true,
        fitContent: false,
        extensionSet: md.ExtensionSet.gitHubFlavored,
        blockSyntaxes: const [ChatDisplayMathSyntax(), _TrackedCodeFence()],
        inlineSyntaxes: [ChatInlineMathSyntax()],
        imageBuilder:
            imageBuilder ??
            (_, _, alt) => Text(
              alt?.isNotEmpty == true ? 'Imagen: $alt' : 'Imagen omitida',
              style: ChatTypography.caption.copyWith(color: colors.muted),
            ),
        onTapLink: (_, href, _) async {
          final uri = href == null ? null : Uri.tryParse(href);
          if (uri == null ||
              !const {'https', 'http'}.contains(uri.scheme) ||
              uri.host.isEmpty ||
              uri.userInfo.isNotEmpty) {
            return;
          }
          try {
            if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
              return;
            }
          } on PlatformException {
            // The system has no usable launcher for this URL.
          }
          if (context.mounted) {
            Notice.show(context, title: 'No se pudo abrir el enlace.');
          }
        },
        styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
          p: body,
          a: body.copyWith(decoration: TextDecoration.underline),
          code: ChatTypography.caption.copyWith(
            fontFamily: BrandTypography.monospace,
            color: colors.ink,
            backgroundColor: colors.selected,
          ),
          blockquoteDecoration: BoxDecoration(
            color: colors.soft,
            border: Border(left: BorderSide(color: colors.line)),
          ),
          codeblockDecoration: const BoxDecoration(),
          tableBorder: TableBorder.all(color: colors.line),
          tableHead: ChatTypography.emphasized.copyWith(color: colors.ink),
          tableBody: ChatTypography.caption.copyWith(color: colors.ink),
        ),
        builders: {
          'pre': _CodeBlockBuilder(
            colors,
            onTerminal,
            diagramExecutor,
            preview,
          ),
          'chat-inline-math': ChatMathBuilder(body, display: false),
          'chat-display-math': ChatMathBuilder(body, display: true),
        },
      ),
    );
  }
}

// Keep CommonMark's fence parsing and mark fences explicitly closed in the
// input. Unclosed fences also produce <pre> elements while a reply streams.
class _TrackedCodeFence extends md.FencedCodeBlockSyntax {
  const _TrackedCodeFence();

  @override
  md.Node parse(md.BlockParser parser) {
    final opening = parser.current;
    final fence = pattern.firstMatch(opening.content)!;
    final marker = fence.namedGroup('backtick') ?? fence.namedGroup('tilde')!;
    final pre = super.parse(parser) as md.Element;

    parser.retreat();
    final last = parser.current;
    parser.advance();
    final closing = pattern.firstMatch(last.content);
    if (!identical(last, opening) && closing != null) {
      final end =
          closing.namedGroup('backtick') ?? closing.namedGroup('tilde')!;
      final info =
          closing.namedGroup('backtickInfo') ??
          closing.namedGroup('tildeInfo')!;
      if (end.startsWith(marker) && info.trim().isEmpty) {
        pre.attributes['closed'] = 'true';
      }
    }
    return pre;
  }
}

class _CodeBlockBuilder extends MarkdownElementBuilder {
  _CodeBlockBuilder(
    this.colors,
    this.onTerminal,
    this.diagramExecutor,
    this.preview,
  );

  final ChatDiagramExecutor? diagramExecutor;
  final bool preview;

  final ChatColors colors;
  final ValueChanged<String>? onTerminal;

  static const _shell = {
    'bash',
    'sh',
    'shell',
    'zsh',
    'fish',
    'powershell',
    'pwsh',
    'cmd',
    'bat',
  };
  static const _session = {
    'console',
    'shellsession',
    'shell-session',
    'terminal',
  };

  /// Text to run in the terminal, or null when the block is not a command.
  /// Untagged blocks are excluded: they are often output, and this executes.
  static String? _command(String? language, String code) {
    final lines = code.split('\n');
    final prompted = lines.where((line) => line.startsWith(r'$ '));
    final text =
        (_session.contains(language) || _shell.contains(language)) &&
            prompted.isNotEmpty
        ? prompted.map((line) => line.substring(2)).join('\n')
        : _shell.contains(language)
        ? code
        : '';
    return text.trim().isEmpty ? null : text;
  }

  @override
  Widget visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final child = element.children?.firstOrNull;
    final language = child is md.Element
        ? child.attributes['class']?.replaceFirst('language-', '').toLowerCase()
        : null;
    final code = element.textContent.replaceFirst(RegExp(r'\n$'), '');
    if (language == 'mermaid') {
      return ChatDiagram(source: code, colors: colors, preview: preview);
    }
    if (language == 'svg') return ChatSvg(source: code, colors: colors);
    if (const {'latex', 'tex', 'math'}.contains(language)) {
      return ChatMath(
        formula: code,
        original: code,
        style: ChatTypography.transcript.copyWith(color: colors.ink),
        display: true,
      );
    }
    final card = _codeCard(context, language, code);
    final tool = switch (language) {
      'dot' || 'graphviz' => ChatDiagramTool.graphviz,
      'plantuml' || 'puml' || 'uml' => ChatDiagramTool.plantuml,
      _ => null,
    };
    if (!preview &&
        tool != null &&
        language != null &&
        element.attributes['closed'] == 'true') {
      return ChatExternalDiagram(
        source: code,
        language: language,
        tool: tool,
        colors: colors,
        fallback: card,
        executor: diagramExecutor,
      );
    }
    return card;
  }

  Widget _codeCard(BuildContext context, String? language, String code) {
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    language ?? 'Código',
                    style: ChatTypography.section.copyWith(color: colors.muted),
                  ),
                ),
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: ChatLayout.navGap,
                      children: [
                        IconAction(
                          label: 'Copiar',
                          icon: Icons.copy,
                          compact: true,
                          borderless: true,
                          foreground: colors.ink,
                          onPressed: () => unawaited(
                            Clipboard.setData(ClipboardData(text: code)),
                          ),
                        ),
                        if ((onTerminal, _command(language, code)) case (
                          final open?,
                          final command?,
                        ))
                          IconAction(
                            label: 'Ejecutar en terminal',
                            icon: Icons.terminal,
                            compact: true,
                            borderless: true,
                            foreground: colors.ink,
                            onPressed: () => open(command),
                          ),
                        IconAction(
                          label: 'Ver completo',
                          icon: Icons.fullscreen,
                          compact: true,
                          borderless: true,
                          foreground: colors.ink,
                          onPressed: () =>
                              _openFullCode(context, language, code),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: ChatLayout.lineWidth, color: colors.line),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: ChatCode(source: code, language: language, colors: colors),
          ),
        ],
      ),
    );
  }

  void _openFullCode(BuildContext context, String? language, String code) {
    final theme = Theme.of(context);
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => Theme(
          data: theme,
          child: Dialog.fullscreen(
            backgroundColor: colors.background,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ScreenHeader(
                  compact: true,
                  title: language ?? 'Código',
                  actions: [
                    IconAction(
                      label: 'Copiar',
                      icon: Icons.copy,
                      onPressed: () => unawaited(
                        Clipboard.setData(ClipboardData(text: code)),
                      ),
                    ),
                    IconAction(
                      label: 'Cerrar pantalla completa',
                      icon: Icons.close,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: WorkspaceLayout.pagePadding,
                    child: SurfaceCard(
                      child: ChatCode(
                        source: code,
                        language: language,
                        colors: colors,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
