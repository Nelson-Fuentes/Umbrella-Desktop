import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/theme/typography.dart';
import 'status_chip.dart';

class Notice extends StatelessWidget {
  const Notice({
    super.key,
    required this.title,
    this.message,
    this.details,
    this.compact = false,
    this.tone = StatusTone.error,
    this.actions = const [],
  });

  final String title;
  final String? message;
  final Widget? details;
  final bool compact;
  final StatusTone tone;
  final List<Widget> actions;

  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> show(
    BuildContext context, {
    required String title,
    StatusTone tone = StatusTone.error,
    List<Widget> actions = const [],
    VoidCallback? onVisible,
  }) {
    return ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        onVisible: onVisible,
        backgroundColor: Colors.transparent,
        elevation: 0,
        content: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: WorkspaceLayout.dialogWidth,
            ),
            child: Notice(title: title, tone: tone, actions: actions),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (ink, background) = tone.colors(context.palette);
    final icon = switch (tone) {
      StatusTone.neutral => Icons.info_outline,
      StatusTone.success => Icons.check_circle_outline,
      StatusTone.warning => Icons.warning_amber_outlined,
      StatusTone.error => Icons.error_outline,
    };
    return Semantics(
      liveRegion: true,
      child: ClipRRect(
        borderRadius: WorkspaceLayout.cardRadius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            border: Border(
              left: BorderSide(color: ink, width: WorkspaceLayout.noticeStripe),
            ),
          ),
          child: Padding(
            padding: compact
                ? ChatLayout.navPadding
                : WorkspaceLayout.cardPadding,
            child: actions.isEmpty
                ? _summary(context, icon, ink)
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final summary = _summary(context, icon, ink);
                      final buttons = Wrap(
                        alignment: WrapAlignment.end,
                        spacing: WorkspaceLayout.controlGap,
                        runSpacing: WorkspaceLayout.controlGap,
                        children: actions,
                      );
                      if (constraints.maxWidth <
                          WorkspaceLayout.responsiveActionsWidth) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: WorkspaceLayout.controlGap,
                          children: [summary, buttons],
                        );
                      }
                      return Row(
                        spacing: WorkspaceLayout.controlGap,
                        children: [
                          Expanded(child: summary),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: constraints.maxWidth / 2,
                            ),
                            child: buttons,
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }

  Widget _summary(BuildContext context, IconData icon, Color ink) => Row(
    spacing: WorkspaceLayout.controlGap,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: ink, size: ChatLayout.iconSize),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WorkspaceLayout.gap,
          children: [
            Text(
              title,
              style:
                  (compact
                          ? ChatTypography.caption
                          : BrandTypography.sectionTitle)
                      .copyWith(color: ink),
            ),
            if (message != null)
              Text(
                message!,
                style: BrandTypography.caption.copyWith(
                  color: context.palette.ink,
                ),
              ),
            ?details,
          ],
        ),
      ),
    ],
  );
}
