import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/app/app.dart';

Future<void> loadBrandFonts() async {
  for (final family in ['Inter', 'Outfit']) {
    await (FontLoader(family)
          ..addFont(rootBundle.load('assets/fonts/$family-Variable.ttf')))
        .load();
  }
  await (FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
      .load();
  await (FontLoader('Liberation Mono')
        ..addFont(rootBundle.load('assets/fonts/LiberationMono-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/LiberationMono-Bold.ttf')))
      .load();
}

const goldenWindowKey = ValueKey('golden-window');

Future<void> pumpGoldenApp(WidgetTester tester, List<Override> overrides) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1440, 900);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    RepaintBoundary(
      key: goldenWindowKey,
      child: ProviderScope(overrides: overrides, child: const UmbrellaApp()),
    ),
  );
  await tester.pumpAndSettle();
}
