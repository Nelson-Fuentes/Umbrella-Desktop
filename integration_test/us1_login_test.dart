import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/app.dart';
import 'package:umbrella_desktop/app/providers.dart';
import 'package:umbrella_desktop/modules/authentication/application/ports/url_launcher_port.dart';
import 'package:umbrella_desktop/src/rust/api/core.dart';
import 'package:umbrella_desktop/src/rust/frb_generated.dart';

class _RecordingLauncher implements UrlLauncherPort {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('fake Device Flow signs in and restores the session on remount', (
    tester,
  ) async {
    const providerMode = String.fromEnvironment('UMBRELLA_PROVIDER_MODE');
    expect(providerMode, 'fake');
    final data = Directory.systemTemp.createTempSync('umbrella-us1-');
    addTearDown(() => data.deleteSync(recursive: true));
    await RustLib.init();
    await initCore(
      config: CoreConfigInput(
        githubClientId: '',
        dataDir: data.path,
        providerMode: providerMode,
        mockProjects: 'empty',
      ),
    );

    final launcher = _RecordingLauncher();
    Widget app() => ProviderScope(
      overrides: [urlLauncherProvider.overrideWithValue(launcher)],
      child: const UmbrellaApp(),
    );

    await tester.pumpWidget(app());
    await _pumpUntil(tester, find.text('Continuar con GitHub'));
    await tester.tap(find.text('Continuar con GitHub'));
    await _pumpUntil(tester, find.text('TEST-CODE'));
    expect(launcher.opened, isEmpty);
    expect(find.text('Inicio de sesión simulado'), findsOneWidget);
    await tester.tap(find.text('Simular autorización'));
    await _pumpUntil(
      tester,
      find.text('Hola, Usuario de prueba'),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app());
    await _pumpUntil(
      tester,
      find.text('Hola, Usuario de prueba'),
    );
    expect(launcher.opened, isEmpty);
  });
}

Future<void> _pumpUntil(WidgetTester tester, Finder expected) async {
  for (var step = 0; step < 60 && expected.evaluate().isEmpty; step++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(expected, findsOneWidget);
}
