import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';
import '../../../../../shared/widgets/status_chip.dart';
import '../../../../../shared/widgets/surface_card.dart';
import '../../../application/chat_controller.dart';

class SkillMenu extends StatefulWidget {
  const SkillMenu({
    super.key,
    required this.load,
    required this.query,
    required this.colors,
    required this.agent,
    required this.onSelected,
    this.onCompact,
  });
  final Future<List<ChatMap>> Function() load;
  final String query;
  final String agent;
  final ChatColors colors;
  final ValueChanged<String> onSelected;
  final VoidCallback? onCompact;

  @override
  SkillMenuState createState() => SkillMenuState();
}

class SkillMenuState extends State<SkillMenu> {
  late Future<List<ChatMap>> _skills = widget.load();
  VoidCallback? _first;
  String? _firstQuery;

  @override
  void didUpdateWidget(covariant SkillMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.agent != widget.agent) {
      _first = null;
      _skills = widget.load();
    }
  }

  bool selectFirst(String query) {
    if (query != _firstQuery) return false;
    final first = _first;
    first?.call();
    return first != null;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<ChatMap>>(
    future: _skills,
    builder: (context, snapshot) {
      final skills = snapshot.data ?? const [];
      final query = widget.query.toLowerCase();
      final options = [
        if (widget.onCompact != null && '/compactar'.startsWith(query))
          (
            name: '/compactar',
            description: 'Resumir el contexto',
            source: 'Umbrella',
            activate: widget.onCompact!,
          ),
        for (final skill in skills)
          if ('/${skill['name']}'.toLowerCase().startsWith(query))
            (
              name: '/${skill['name']}',
              description: skill['description'] as String? ?? '',
              source: skill['level'] == 'project' ? 'Proyecto' : 'Usuario',
              activate: () => widget.onSelected('/${skill['name']} '),
            ),
      ];
      _first = options.firstOrNull?.activate;
      _firstQuery = widget.query;
      if (options.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: ChatLayout.rowGap),
        child: SurfaceCard(
          elevation: ChatLayout.menuElevation,
          padding: ChatLayout.overlayPadding,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxHeight: ChatLayout.selectorMaxHeight / 2,
            ),
            child: ListView(
              primary: false,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                for (final (index, option) in options.indexed)
                  _row(
                    option.name,
                    option.description,
                    option.source,
                    option.activate,
                    index == 0,
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _row(
    String name,
    String description,
    String source,
    VoidCallback onTap,
    bool selected,
  ) => Semantics(
    selected: selected,
    child: Ink(
      decoration: BoxDecoration(
        color: selected ? widget.colors.selected : null,
        borderRadius: ChatLayout.controlRadius,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: ChatLayout.controlRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: ChatLayout.navHeight),
          child: Padding(
            padding: ChatLayout.navPadding,
            child: Row(
              spacing: ChatLayout.gap,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: ChatTypography.emphasized.copyWith(
                          color: widget.colors.ink,
                        ),
                      ),
                      if (description.isNotEmpty)
                        Text(
                          description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ChatTypography.caption.copyWith(
                            color: widget.colors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
                StatusChip(label: source),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
