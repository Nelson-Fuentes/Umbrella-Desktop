import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/dialog_frame.dart';
import '../../../../../shared/widgets/sidebar_navigation.dart';
import '../../../../../shared/widgets/state_card.dart';
import '../../../../../shared/widgets/surface_row.dart';
import '../../../application/chat_controller.dart';

class ChatSearchDialog extends StatefulWidget {
  const ChatSearchDialog({
    super.key,
    required this.sessions,
    required this.onOpen,
    required this.colors,
    required this.actions,
  });
  final List<ChatSessionSummary> sessions;
  final ValueChanged<String> onOpen;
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
    final sessions = widget.sessions.where(
      (session) => session.title.toLowerCase().contains(_search),
    );
    final actions = widget.actions.entries.where(
      (entry) => entry.key.toLowerCase().contains(_search),
    );
    return DialogFrame(
      title: 'Buscar sesiones y acciones',
      alignment: Alignment.topCenter,
      insetPadding: ChatLayout.searchInset,
      width: ChatLayout.searchWidth,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WorkspaceLayout.gap,
        children: [
          TextField(
            autofocus: true,
            onChanged: (value) =>
                setState(() => _search = value.trim().toLowerCase()),
            decoration: const InputDecoration(
              labelText: 'Buscar',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          if (sessions.isNotEmpty) ...[
            const SidebarCaption('Sesiones'),
            for (final session in sessions)
              SurfaceRow(
                child: Text(session.title),
                onTap: () {
                  Navigator.pop(context);
                  widget.onOpen(session.id);
                },
              ),
          ],
          if (actions.isNotEmpty) ...[
            const SidebarCaption('Acciones'),
            for (final action in actions)
              SurfaceRow(
                child: Row(
                  spacing: WorkspaceLayout.gap,
                  children: [
                    Expanded(child: Text(action.key)),
                    if (action.key == 'Nueva sesión')
                      Text(
                        'Ctrl N',
                        style: ChatTypography.shortcut.copyWith(
                          color: colors.muted,
                        ),
                      ),
                  ],
                ),
                onTap: () {
                  Navigator.pop(context);
                  action.value();
                },
              ),
          ],
          if (sessions.isEmpty && actions.isEmpty)
            const StateCard.empty(title: 'Sin resultados', compact: true),
        ],
      ),
    );
  }
}
