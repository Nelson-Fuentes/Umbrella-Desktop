import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({super.key});

  @override
  Widget build(BuildContext context) => Text(
    'Aún no tienes proyectos',
    textAlign: TextAlign.center,
    style: BrandTypography.workspaceLabel(15, color: BrandColors.mutedText),
  );
}
