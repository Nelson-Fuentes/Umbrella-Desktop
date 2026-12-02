@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/app/providers.dart';

import '../helpers/fake_auth_repository.dart';
import 'golden_setup.dart';

void main() {
  setUpAll(loadBrandFonts);

  testWidgets('login inicial a 1440 × 900', (tester) async {
    final auth = FakeAuthRepository();
    addTearDown(auth.events.close);
    await pumpGoldenApp(tester, [
      authRepositoryProvider.overrideWithValue(auth),
    ]);

    expect(find.text('Continuar con GitHub'), findsOneWidget);
    await expectLater(
      find.byKey(goldenWindowKey),
      matchesGoldenFile('login_screen.png'),
    );
  });
}
