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
import 'chat_diagram.dart';

class ChatMarkdown extends StatelessWidget {
  const ChatMarkdown({
    super.key,
    required this.text,
    required this.colors,
    this.onTerminal,
  });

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
            error: colors.accent,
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
        imageBuilder: (_, _, alt) => Text(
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
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No se pudo abrir el enlace.')),
            );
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
        builders: {'pre': _CodeBlockBuilder(colors, onTerminal)},
      ),
    );
  }
}

class _CodeBlockBuilder extends MarkdownElementBuilder {
  _CodeBlockBuilder(this.colors, this.onTerminal);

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
  static const _session = {'console', 'shellsession', 'shell-session', 'terminal'};

  /// Text to run in the terminal, or null when the block is not a command.
  /// Untagged blocks are excluded: they are often output, and this executes.
  static String? _command(String? language, String code) {
    final lines = code.split('\n');
    final prompted = lines.where((line) => line.startsWith(r'$ '));
    final text = (_session.contains(language) || _shell.contains(language)) &&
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
    final source = SelectableText(
      code,
      style: ChatTypography.caption.copyWith(
        fontFamily: BrandTypography.monospace,
        color: colors.ink,
      ),
    );
    if (language == 'mermaid') return ChatDiagram(source: code, colors: colors);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.line),
        borderRadius: ChatLayout.cardRadius,
      ),
      child: Padding(
        padding: ChatLayout.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ChatLayout.tightGap,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    language ?? 'Código',
                    style: ChatTypography.caption.copyWith(color: colors.muted),
                  ),
                ),
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => unawaited(
                            Clipboard.setData(ClipboardData(text: code)),
                          ),
                          child: const Text('Copiar'),
                        ),
                        if ((onTerminal, _command(language, code))
                            case (final open?, final command?))
                          TextButton(
                            onPressed: () => open(command),
                            child: const Text('Ejecutar en terminal'),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: ChatLayout.lineWidth, color: colors.line),
            source,
          ],
        ),
      ),
    );
  }
}
