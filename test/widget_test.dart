import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/app/app.dart';
import 'package:umbrella_desktop/app/providers.dart';
import 'package:umbrella_desktop/main.dart' show buildStartupApp;

import 'helpers/pump_app.dart';
import 'helpers/fake_auth_repository.dart';

void main() {
  testWidgets('La aplicación abre en /login', (tester) async {
    final repository = FakeAuthRepository();
    addTearDown(repository.events.close);
    await pumpApp(
      tester,
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    final context = tester.element(find.byType(UmbrellaApp));
    final router = ProviderScope.containerOf(context).read(routerProvider);
    expect(router.routeInformationProvider.value.uri.path, '/login');
  });

  testWidgets('reports a Core init failure and renders an error screen', (
    tester,
  ) async {
    final error = StateError('init failed');
    final app = await buildStartupApp(() async => throw error);
    expect(tester.takeException(), same(error));
    await tester.pumpWidget(app);
    expect(find.text('No pudimos iniciar Umbrella Projects.'), findsOneWidget);
  });

  testWidgets('can retry restoring a malformed session from splash', (
    tester,
  ) async {
    final repository = FakeAuthRepository()..restoreFails = true;
    addTearDown(repository.events.close);
    await pumpApp(
      tester,
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    expect(find.text('No pudimos restaurar la sesión'), findsOneWidget);
    repository.restoreFails = false;
    await tester.tap(find.byTooltip('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Inicia sesión para continuar'), findsOneWidget);
  });
}
