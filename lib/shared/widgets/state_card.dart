import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/theme/typography.dart';
import 'notice.dart';
import 'surface_card.dart';

class StateCard extends StatelessWidget {
  const StateCard.loading({
    super.key,
    required this.title,
    this.message,
    this.compact = false,
    this.progress,
  }) : _loading = true,
       _error = false,
       actions = const [];

  const StateCard.empty({
    super.key,
    required this.title,
    this.message,
    this.actions = const [],
    this.compact = false,
  }) : _loading = false,
       _error = false,
       progress = null;

  const StateCard.error({
    super.key,
    required this.title,
    this.message,
    this.actions = const [],
  }) : _loading = false,
       _error = true,
       compact = false,
       progress = null;

  final String title;
  final String? message;
  final List<Widget> actions;
  final bool compact;
  final double? progress;
  final bool _loading;
  final bool _error;

  @override
  Widget build(BuildContext context) {
    if (_error) return Notice(title: title, message: message, actions: actions);
    final textAlign = compact ? TextAlign.start : TextAlign.center;
    final content = Semantics(
      liveRegion: _loading,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WorkspaceLayout.controlGap,
        children: [
          Text(
            title,
            style: compact
                ? ChatTypography.shortcut.copyWith(color: context.palette.muted)
                : BrandTypography.sectionTitle,
            textAlign: textAlign,
          ),
          if (message != null)
            Text(
              message!,
              style: BrandTypography.caption.copyWith(
                color: context.palette.muted,
              ),
              textAlign: textAlign,
            ),
          if (_loading)
            LinearProgressIndicator(
              value: progress,
              minHeight: WorkspaceLayout.progressHeight,
              semanticsLabel: title,
            ),
          if (actions.isNotEmpty)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: WorkspaceLayout.controlGap,
              children: actions,
            ),
        ],
      ),
    );
    return compact ? content : SurfaceCard(child: content);
  }
}
