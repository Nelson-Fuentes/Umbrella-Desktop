import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/theme/typography.dart';

class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: compact ? 10 : 14,
    children: [
      SvgPicture.asset(
        context.palette.logo,
        width: compact ? ChatLayout.logoWidth : 40,
        height: compact ? ChatLayout.logoHeight : 43,
        excludeFromSemantics: true,
      ),
      Text(
        'Umbrella',
        style: (compact ? ChatTypography.wordmark : BrandTypography.lockup)
            .copyWith(color: context.brand.onSurface),
      ),
      if (!compact)
        Text(
          'PROJECTS',
          style: BrandTypography.chip.copyWith(
            color: context.brand.onSurfaceVariant,
          ),
        ),
    ],
  );
}
