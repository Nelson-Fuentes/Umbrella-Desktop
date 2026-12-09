import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/tokens.dart';
import '../../app/theme/typography.dart';
import 'brand_lockup.dart';
import 'dialog_frame.dart';
import 'icon_action.dart';
import 'notice.dart';
import 'status_chip.dart';

enum SidebarSection { overview, chat, vault, configuration, projects }

typedef SidebarSession = ({
  String id,
  String title,
  int updatedAt,
  bool running,
  bool unread,
});

class SidebarHistory {
  const SidebarHistory({
    required this.sessions,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
    this.selected,
  });

  final List<SidebarSession> sessions;
  final String? selected;
  final ValueChanged<String> onOpen;
  final void Function(String, String)? onRename;
  final ValueChanged<String>? onDelete;
}

class ProjectSidebar extends StatelessWidget {
  const ProjectSidebar({
    super.key,
    this.project,
    this.footer,
    this.history,
    this.extra,
    this.selected,
    this.onTheme,
    this.onNewSession,
    this.onSearch,
    this.onOverview,
    this.onChat,
    this.onVault,
    this.onConfiguration,
    this.onProjects,
  });

  final Widget? project, footer, extra;
  final SidebarHistory? history;
  final SidebarSection? selected;
  final VoidCallback? onTheme,
      onNewSession,
      onSearch,
      onOverview,
      onChat,
      onVault,
      onConfiguration,
      onProjects;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget destination(
      SidebarSection section,
      String label,
      IconData icon,
      VoidCallback? open,
    ) => SidebarNavItem(
      label: label,
      leading: Icon(icon, size: ChatLayout.iconSize),
      selected: selected == section,
      onPressed: selected == section ? null : open,
    );

    return SidebarSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: ChatLayout.brandPadding,
            child: Row(
              children: [
                const Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: BrandLockup(compact: true),
                  ),
                ),
                if (onTheme case final toggle?)
                  IconAction(
                    label: dark
                        ? 'Cambiar a tema claro'
                        : 'Cambiar a tema oscuro',
                    icon: dark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    onPressed: toggle,
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                ?project,
                Padding(
                  padding: ChatLayout.newSessionPadding,
                  child: FilledButton(
                    onPressed: onNewSession,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: ChatLayout.navContentGap,
                      children: [
                        const Icon(Icons.add, size: ChatLayout.iconSize),
                        const Flexible(child: Text('Nueva sesión')),
                        Text('Ctrl N', style: ChatTypography.shortcut),
                      ],
                    ),
                  ),
                ),
                SidebarNavItem(
                  label: 'Buscar',
                  leading: const Icon(Icons.search, size: ChatLayout.iconSize),
                  trailing: Text('Ctrl K', style: ChatTypography.shortcut),
                  onPressed: onSearch,
                ),
                destination(
                  SidebarSection.overview,
                  'Vista general',
                  Icons.dashboard_outlined,
                  onOverview,
                ),
                destination(
                  SidebarSection.chat,
                  'Chat',
                  Icons.chat_bubble_outline,
                  onChat,
                ),
                if (onVault != null)
                  destination(
                    SidebarSection.vault,
                    'Notas del Vault',
                    Icons.menu_book_outlined,
                    onVault,
                  ),
                destination(
                  SidebarSection.configuration,
                  'Configuración',
                  Icons.settings_outlined,
                  onConfiguration,
                ),
                if (onProjects != null)
                  destination(
                    SidebarSection.projects,
                    'Todos los proyectos',
                    Icons.folder_open_outlined,
                    onProjects,
                  ),
                if (history case final history?)
                  ..._historyRows(context, history),
                ?extra,
              ],
            ),
          ),
          if (footer case final user?)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: context.palette.line)),
              ),
              child: user,
            ),
        ],
      ),
    );
  }

  Iterable<Widget> _historyRows(
    BuildContext context,
    SidebarHistory history,
  ) sync* {
    final today = DateTime.now();
    bool isToday(SidebarSession session) => DateUtils.isSameDay(
      today,
      DateTime.fromMillisecondsSinceEpoch(session.updatedAt * 1000),
    );
    final colors = context.palette;
    final groups = {
      'Hoy': history.sessions.where(isToday),
      'Anteriores': history.sessions.where((session) => !isToday(session)),
    };
    for (final group in groups.entries) {
      if (group.value.isEmpty) continue;
      yield SidebarCaption(group.key);
      for (final session in group.value) {
        yield Padding(
          padding: const EdgeInsets.only(bottom: ChatLayout.navGap),
          child: Row(
            spacing: ChatLayout.sessionActionGap,
            children: [
              Expanded(
                child: SidebarNavItem(
                  label: session.title,
                  selected: session.id == history.selected,
                  emphasized: session.unread && !session.running,
                  onPressed: () => history.onOpen(session.id),
                  trailing: session.running
                      ? Semantics(
                          label: 'Respondiendo',
                          child: Icon(
                            Icons.circle,
                            color: colors.button,
                            size: ChatLayout.statusDot,
                          ),
                        )
                      : session.unread
                      ? Semantics(
                          label: 'Respuesta nueva',
                          child: Icon(
                            Icons.check_circle,
                            color: colors.success,
                            size: ChatLayout.statusDot,
                          ),
                        )
                      : null,
                ),
              ),
              if ((history.onRename, history.onDelete) case (
                final rename?,
                final delete?,
              ))
                IconAction(
                  compact: true,
                  borderless: true,
                  label: 'Renombrar o eliminar sesión',
                  icon: Icons.more_horiz,
                  onPressed: () => showDialog<void>(
                    context: context,
                    barrierColor: colors.scrim,
                    builder: (_) => _SessionEditDialog(
                      session: session,
                      onRename: (title) => rename(session.id, title),
                      onDelete: () => delete(session.id),
                    ),
                  ),
                ),
            ],
          ),
        );
      }
    }
  }
}

class _SessionEditDialog extends StatefulWidget {
  const _SessionEditDialog({
    required this.session,
    required this.onRename,
    required this.onDelete,
  });

  final SidebarSession session;
  final ValueChanged<String> onRename;
  final VoidCallback onDelete;

  @override
  State<_SessionEditDialog> createState() => _SessionEditDialogState();
}

class _SessionEditDialogState extends State<_SessionEditDialog> {
  late final _title = TextEditingController(text: widget.session.title);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save(String value) {
    final title = value.trim();
    if (title.isEmpty) return;
    Navigator.pop(context);
    widget.onRename(title);
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: context.palette.scrim,
      builder: (dialog) => DialogFrame(
        title: 'Eliminar esta sesión',
        width: ChatLayout.dialogWidth,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WorkspaceLayout.controlGap,
          children: [
            const Text(
              'Se borra el historial que guarda Umbrella. No se borra lo que conserve cada agente ni los cambios en el repositorio.',
            ),
            if (widget.session.running)
              const Notice(
                title:
                    'La respuesta en curso se detendrá antes de eliminar la sesión.',
                tone: StatusTone.warning,
              ),
          ],
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancelar'),
          ),
          DestructiveAction(
            label: 'Eliminar',
            icon: Icons.delete_outline,
            onPressed: () => Navigator.pop(dialog, true),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    Navigator.pop(context);
    widget.onDelete();
  }

  @override
  Widget build(BuildContext context) => DialogFrame(
    title: 'Renombrar o eliminar sesión',
    width: ChatLayout.dialogWidth,
    content: TextField(
      controller: _title,
      autofocus: true,
      decoration: const InputDecoration(labelText: 'Nombre de la sesión'),
      onSubmitted: _save,
    ),
    actions: [
      OutlinedButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      DestructiveAction(
        label: 'Eliminar',
        icon: Icons.delete_outline,
        onPressed: _confirmDelete,
      ),
      ValueListenableBuilder(
        valueListenable: _title,
        builder: (context, value, _) => FilledButton(
          onPressed: value.text.trim().isEmpty ? null : () => _save(value.text),
          child: const Text('Guardar nombre'),
        ),
      ),
    ],
  );
}

class SidebarSurface extends StatelessWidget {
  const SidebarSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: context.palette.sidebar,
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: context.palette.line)),
      ),
      child: Padding(padding: ChatLayout.sidebarPadding, child: child),
    ),
  );
}

class SidebarNavItem extends StatelessWidget {
  const SidebarNavItem({
    super.key,
    required this.label,
    this.leading,
    this.trailing,
    this.selected = false,
    this.emphasized = false,
    this.onPressed,
  });

  final String label;
  final Widget? leading;
  final Widget? trailing;
  final bool selected;
  final bool emphasized;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.palette;
    final shape = RoundedRectangleBorder(
      borderRadius: ChatLayout.controlRadius,
    );
    final content = Row(
      spacing: ChatLayout.navContentGap,
      children: [
        ?leading,
        Expanded(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        ?trailing,
      ],
    );
    final textStyle = selected || emphasized
        ? ChatTypography.emphasized
        : ChatTypography.navigation;
    return Semantics(
      selected: selected ? true : null,
      child: onPressed == null
          ? Container(
              constraints: const BoxConstraints(
                minHeight: ChatLayout.navHeight,
              ),
              padding: ChatLayout.navPadding,
              decoration: ShapeDecoration(
                color: selected ? colors.selected : Colors.transparent,
                shape: shape,
              ),
              child: DefaultTextStyle(
                style: textStyle.copyWith(
                  color: selected ? colors.ink : colors.muted,
                ),
                child: content,
              ),
            )
          : TextButton(
              onPressed: onPressed,
              style: visibleButtonFocus(
                TextButton.styleFrom(
                  minimumSize: const Size(0, ChatLayout.navHeight),
                  padding: ChatLayout.navPadding,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: shape,
                  textStyle: textStyle,
                  iconSize: ChatLayout.iconSize,
                ).copyWith(
                  foregroundColor: WidgetStateProperty.resolveWith(
                    (states) => selected || states.contains(WidgetState.hovered)
                        ? colors.ink
                        : colors.muted,
                  ),
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (states) => selected
                        ? colors.selected
                        : states.contains(WidgetState.hovered)
                        ? colors.soft
                        : Colors.transparent,
                  ),
                  overlayColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                ),
                colors.button,
              ),
              child: content,
            ),
    );
  }
}

class SidebarCaption extends StatelessWidget {
  const SidebarCaption(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: ChatLayout.groupPadding,
    child: Semantics(
      header: true,
      child: Text(
        label,
        style: ChatTypography.section.copyWith(color: context.palette.muted),
      ),
    ),
  );
}
