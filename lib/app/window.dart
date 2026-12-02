import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

Future<void> configureWindow() async {
  await windowManager.ensureInitialized();
  await windowManager.waitUntilReadyToShow(
    const WindowOptions(
      title: 'Umbrella Projects',
      minimumSize: Size(960, 640),
    ),
    () async {
      await windowManager.show();
      await windowManager.focus();
    },
  );
}
