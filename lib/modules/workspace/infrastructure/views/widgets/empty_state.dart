import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, this.message = 'Aún no tienes proyectos'});

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    textAlign: TextAlign.center,
    style: BrandTypography.workspaceLabel(
      15,
      color: context.brand.onSurfaceVariant,
    ),
  );
}
