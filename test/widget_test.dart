import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/app/app.dart';
import 'package:umbrella_desktop/app/providers.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets('La aplicación abre en /login', (tester) async {
    await pumpApp(tester);
    final context = tester.element(find.byType(UmbrellaApp));
    final router = ProviderScope.containerOf(context).read(routerProvider);
    expect(router.routeInformationProvider.value.uri.path, '/login');
  });
}
