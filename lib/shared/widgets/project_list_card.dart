import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/theme/typography.dart';

class ProjectListCard extends StatelessWidget {
  const ProjectListCard({
    super.key,
    required this.title,
    required this.detail,
    required this.actions,
    this.active = false,
    this.onTap,
    this.tapKey,
  });

  final String title;
  final String detail;
  final List<ProjectListCardAction> actions;
  final bool active;
  final VoidCallback? onTap;
  final Key? tapKey;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    final summary = Row(
      spacing: 12,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: BrandColors.primary.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.insert_chart_outlined,
            color: BrandColors.primary,
            size: 20,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: BrandTypography.loginTitle.copyWith(
                    fontSize: 16,
                    color: BrandColors.text,
                  ),
                ),
              ),
              Text(
                detail,
                style: BrandTypography.workspaceLabel(
                  13,
                  color: BrandColors.mutedText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final buttons = Wrap(
      alignment: WrapAlignment.end,
      spacing: ProjectListCardAction.spacing,
      runSpacing: ProjectListCardAction.spacing,
      children: actions,
    );
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: LayoutBuilder(
        builder: (_, constraints) {
          final actionsWidth =
              actions.length * ProjectListCardAction.extent +
              (actions.length - 1) * ProjectListCardAction.spacing;
          if (constraints.maxWidth < 200 + actionsWidth) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [summary, buttons],
            );
          }
          return Row(
            spacing: 12,
            children: [
              Expanded(child: summary),
              buttons,
            ],
          );
        },
      ),
    );
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: active ? BrandColors.primary : BrandColors.border,
        ),
      ),
      child: tapKey != null || onTap != null
          ? InkWell(
              key: tapKey,
              borderRadius: radius,
              onTap: onTap,
              child: content,
            )
          : content,
    );
  }
}

class ProjectListCardAction extends StatelessWidget {
  const ProjectListCardAction({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.filled = false,
  });

  static const double extent = 40;
  static const double spacing = 12;

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: Icon(icon, size: 20),
    style: IconButton.styleFrom(
      minimumSize: Size.zero,
      fixedSize: const Size.square(extent),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      foregroundColor: filled ? Colors.white : BrandColors.primary,
      backgroundColor: filled ? BrandColors.primary : Colors.white,
      disabledBackgroundColor: filled
          ? BrandColors.workspaceHover
          : Colors.white,
      side: filled ? null : const BorderSide(color: BrandColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
