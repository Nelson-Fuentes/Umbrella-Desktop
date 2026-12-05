import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';

class ConfigPill extends StatelessWidget {
  const ConfigPill(this.label, {super.key}) : _muted = false;
  const ConfigPill.muted(this.label, {super.key}) : _muted = true;

  final String label;
  final bool _muted;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: _muted
          ? BrandColors.mutedText.withValues(alpha: .14)
          : BrandColors.primary.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Text(
        label,
        style: BrandTypography.workspaceLabel(
          12,
          weight: 600,
          color: _muted ? const Color(0xFF50535D) : BrandColors.primary,
        ),
      ),
    ),
  );
}
