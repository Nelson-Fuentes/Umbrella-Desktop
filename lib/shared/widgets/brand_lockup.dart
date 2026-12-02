import 'package:material_ui/material_ui.dart';

class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key});

  @override
  Widget build(BuildContext context) => Text(
    'Umbrella Projects',
    style: Theme.of(context).textTheme.titleLarge,
  );
}
