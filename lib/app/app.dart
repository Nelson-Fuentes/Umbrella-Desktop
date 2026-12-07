import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'theme/app_theme.dart';

class UmbrellaApp extends ConsumerWidget {
  const UmbrellaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Umbrella Projects',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    darkTheme: darkAppTheme,
    routerConfig: ref.watch(routerProvider),
  );
}
