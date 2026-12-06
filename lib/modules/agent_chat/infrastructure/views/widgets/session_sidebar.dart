import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../application/chat_controller.dart';

class SessionSidebar extends StatelessWidget {
  const SessionSidebar({super.key, required this.chat, required this.colors});
  final ChatController chat;
  final ChatColors colors;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    bool isToday(ChatSessionSummary session) => DateUtils.isSameDay(
      today,
      DateTime.fromMillisecondsSinceEpoch(session.updatedAt * 1000),
    );
    final groups = {
      'HOY': chat.sessions.where(isToday),
      'ANTERIORES': chat.sessions.where((session) => !isToday(session)),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in groups.entries)
          if (group.value.isNotEmpty) ...[
            Padding(
              padding: ChatLayout.groupPadding,
              child: Text(
                group.key,
                style: ChatTypography.section.copyWith(color: colors.muted),
              ),
            ),
            for (final session in group.value)
              ListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                minTileHeight: ChatLayout.navHeight,
                contentPadding: ChatLayout.navPadding,
                shape: const RoundedRectangleBorder(
                  borderRadius: ChatLayout.controlRadius,
                ),
                selected: session.id == chat.sessionId,
                selectedTileColor: colors.selected,
                selectedColor: colors.ink,
                onTap: () => chat.open(session.id),
                title: Text(
                  session.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ChatTypography.navigation.copyWith(color: colors.ink),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: ChatLayout.tightGap,
                  children: [
                    if (session.running)
                      Semantics(
                        label: 'Respondiendo',
                        child: Icon(
                          Icons.circle,
                          color: colors.accent,
                          size: ChatLayout.statusDot,
                        ),
                      ),
                    IconButton(
                      tooltip: 'Renombrar o eliminar sesión',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.more_horiz,
                        color: colors.muted,
                        size: ChatLayout.iconSize,
                      ),
                      onPressed: () => showDialog<void>(
                        context: context,
                        barrierColor: colors.scrim,
                        builder: (_) => Theme(
                          data: Theme.of(context),
                          child: SessionEditDialog(
                            session: session,
                            chat: chat,
                            colors: colors,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
      ],
    );
  }
}

class SessionEditDialog extends StatefulWidget {
  const SessionEditDialog({
    super.key,
    required this.session,
    required this.chat,
    required this.colors,
  });
  final ChatSessionSummary session;
  final ChatController chat;
  final ChatColors colors;

  @override
  State<SessionEditDialog> createState() => _SessionEditDialogState();
}

class _SessionEditDialogState extends State<SessionEditDialog> {
  late final _title = TextEditingController(text: widget.session.title);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final session = widget.session;
    return Dialog(
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: ChatLayout.overlayRadius,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ChatLayout.dialogWidth),
        child: Padding(
          padding: ChatLayout.dialogPadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: ChatLayout.gap,
            children: [
              Text(
                'Eliminar esta sesión',
                style: ChatTypography.dialogTitle.copyWith(color: colors.ink),
              ),
              TextField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Nombre de la sesión',
                ),
              ),
              Text(
                'Se borra el historial que guarda Umbrella. No se borra lo que conserve cada agente ni los cambios en el repositorio.',
                style: ChatTypography.noticeBody.copyWith(color: colors.ink),
              ),
              if (session.running)
                Text(
                  'La respuesta en curso se detendrá antes de eliminar la sesión.',
                  style: ChatTypography.noticeBody.copyWith(color: colors.ink),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: ChatLayout.gap,
                  runSpacing: ChatLayout.rowGap,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancelar'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        final title = _title.text.trim();
                        if (title.isEmpty) return;
                        Navigator.pop(context);
                        widget.chat.rename(session.id, title);
                      },
                      child: const Text('Guardar nombre'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.accent,
                        foregroundColor: colors.ink,
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        widget.chat.delete(session.id);
                      },
                      child: const Text('Eliminar'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChatSearchDialog extends StatefulWidget {
  const ChatSearchDialog({
    super.key,
    required this.chat,
    required this.colors,
    required this.actions,
  });
  final ChatController chat;
  final ChatColors colors;
  final Map<String, VoidCallback> actions;
  @override
  State<ChatSearchDialog> createState() => _ChatSearchDialogState();
}

class _ChatSearchDialogState extends State<ChatSearchDialog> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final sessions = widget.chat.sessions.where(
      (session) => session.title.toLowerCase().contains(_search),
    );
    final actions = widget.actions.entries.where(
      (entry) => entry.key.toLowerCase().contains(_search),
    );
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: ChatLayout.searchInset,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: ChatLayout.overlayRadius,
      ),
      child: SizedBox(
        width: ChatLayout.searchWidth,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxHeight: ChatLayout.panelContentHeight,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: ChatLayout.overlayPadding,
            children: [
              TextField(
                autofocus: true,
                onChanged: (value) =>
                    setState(() => _search = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Buscar sesiones y acciones',
                ),
              ),
              if (sessions.isNotEmpty) ...[
                Padding(
                  padding: ChatLayout.groupPadding,
                  child: Text(
                    'SESIONES',
                    style: ChatTypography.section.copyWith(color: colors.muted),
                  ),
                ),
                for (final session in sessions)
                  ListTile(
                    dense: true,
                    title: Text(session.title),
                    onTap: () {
                      Navigator.pop(context);
                      widget.chat.open(session.id);
                    },
                  ),
              ],
              if (actions.isNotEmpty) ...[
                Padding(
                  padding: ChatLayout.groupPadding,
                  child: Text(
                    'ACCIONES',
                    style: ChatTypography.section.copyWith(color: colors.muted),
                  ),
                ),
                for (final action in actions)
                  ListTile(
                    dense: true,
                    title: Text(action.key),
                    onTap: () {
                      Navigator.pop(context);
                      action.value();
                    },
                  ),
              ],
              if (sessions.isEmpty && actions.isEmpty)
                Padding(
                  padding: ChatLayout.navPadding,
                  child: Text(
                    'Sin resultados',
                    style: ChatTypography.caption.copyWith(color: colors.muted),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
