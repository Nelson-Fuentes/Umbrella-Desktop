import 'package:material_ui/material_ui.dart';

import '../../../../../app/theme/tokens.dart';
import '../../../../../app/theme/typography.dart';

class ProjectConfigDialog extends AlertDialog {
  ProjectConfigDialog({
    super.key,
    super.icon,
    super.scrollable,
    required super.title,
    required super.content,
    required super.actions,
  }) : super(
         titleTextStyle: BrandTypography.sectionTitle,
         backgroundColor: BrandColors.workspaceCardBackground,
         surfaceTintColor: Colors.transparent,
         shape: const RoundedRectangleBorder(
           borderRadius: BorderRadius.all(Radius.circular(14)),
           side: BorderSide(color: BrandColors.workspaceCardBorder),
         ),
       );
}
