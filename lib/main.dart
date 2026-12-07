import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/config.dart';
import 'app/theme/app_theme.dart';
import 'app/window.dart';
import 'src/rust/api/core.dart';
import 'src/rust/frb_generated.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = await buildStartupApp(() async {
    await RustLib.init();
    await initCore(config: readCoreConfig());
  });
  await configureWindow();
  runApp(app);
}

Future<Widget> buildStartupApp(Future<void> Function() initializeCore) async {
  try {
    await initializeCore();
  } catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    return MaterialApp(
      theme: appTheme,
      darkTheme: darkAppTheme,
      home: const Scaffold(
        body: Center(child: Text('No pudimos iniciar Umbrella Projects.')),
      ),
    );
  }
  return const ProviderScope(child: UmbrellaApp());
}
