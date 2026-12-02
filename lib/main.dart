import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/config.dart';
import 'app/window.dart';
import 'src/rust/api/core.dart';
import 'src/rust/frb_generated.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RustLib.init();
  await initCore(config: readCoreConfig());
  await configureWindow();
  runApp(const ProviderScope(child: UmbrellaApp()));
}
