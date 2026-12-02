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
        'assets/brand/isotipo.svg',
        width: compact ? 22 : 40,
        height: compact ? 24 : 43,
        excludeFromSemantics: true,
      ),
      Text(
        'Umbrella',
        style: BrandTypography.lockup.copyWith(
          color: BrandColors.text,
          fontSize: compact ? 16 : 28,
        ),
      ),
      if (!compact)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: BrandColors.accent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'PROJECTS',
            style: BrandTypography.chip.copyWith(color: Colors.white),
          ),
        ),
    ],
  );
}
