import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/tokens.dart';
import 'package:umbrella_desktop/modules/authentication/application/ports/url_launcher_port.dart';
import 'package:umbrella_desktop/modules/authentication/application/services/login_controller.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/login_challenge.dart';
import 'package:umbrella_desktop/modules/authentication/domain/enums/login_failure.dart';
import 'package:umbrella_desktop/modules/authentication/domain/repositories/auth_repository.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/login_screen.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/widgets/device_code_panel.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/widgets/provider_button.dart';
import 'package:umbrella_desktop/shared/widgets/brand_lockup.dart';
import 'package:umbrella_desktop/shared/widgets/surface_card.dart';

import '../../../../helpers/fake_auth_repository.dart';

class _Launcher implements UrlLauncherPort {
  @override
  Future<bool> open(Uri uri) async => true;
}

void main() {
  final card = find.byWidgetPredicate(
    (widget) =>
        widget is SurfaceCard && widget.padding == WorkspaceLayout.loginPadding,
  );

  testWidgets('device codes stay on one line inside the 420 px card', (
    tester,
  ) async {
    for (final code in ['ABCD-1234', 'ABCD-1234-EFGH-5678-IJKL-9012']) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 420,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 37),
                  child: DeviceCodePanel(
                    challenge: LoginChallenge(
                      attemptId: 'attempt',
                      expiresIn: const Duration(minutes: 5),
                      pollInterval: const Duration(seconds: 1),
                      userCode: code,
                      verificationUri: Uri.parse(
                        'https://github.com/login/device',
                      ),
                    ),
                    onOpen: () {},
                    onCancel: () {},
                    onSimulate: () {},
                    polling: false,
                    browserFailed: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final text = find.text(code);
      expect(text, findsOneWidget);
      final selectable = find.ancestor(
        of: text,
        matching: find.byType(SelectableText),
      );
      expect(tester.widget<SelectableText>(selectable).maxLines, 1);
      final copy = find.byTooltip('Copiar código');
      expect(
        tester.getRect(text).right,
        lessThanOrEqualTo(tester.getRect(copy).left),
      );
      expect(
        find.textContaining('No pudimos abrir el navegador'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FilledButton, 'Abrir github.com/login/device'),
        findsOneWidget,
      );
    }
    final messenger = tester.binding.defaultBinaryMessenger;
    String? copied;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.tap(find.byTooltip('Copiar enlace'));
    await tester.pumpAndSettle();
    expect(copied, 'https://github.com/login/device');
    expect(find.text('Enlace copiado'), findsOneWidget);
  });

  testWidgets('login uses the mockup card, lockup and button dimensions', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    final controller = LoginController(
      repository,
      _Launcher(),
      (_) => fail('unexpected login'),
    );
    addTearDown(repository.events.close);
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(controller: controller)),
    );
    await tester.pumpAndSettle();

    final lockup = find.byType(BrandLockup);
    expect(tester.getSize(card).width, WorkspaceLayout.loginWidth);
    expect(
      tester.getTopLeft(card).dy - tester.getBottomLeft(lockup).dy,
      WorkspaceLayout.loginLockupGap,
    );
    final subtitle = find.text(
      'Accede con tu proveedor de identidad para entrar a tu workspace de proyectos.',
    );
    final github = find.widgetWithText(FilledButton, 'Continuar con GitHub');
    expect(
      tester.getTopLeft(github).dy - tester.getBottomLeft(subtitle).dy,
      WorkspaceLayout.loginContentGap,
    );
    final [umbrella, githubIcon] = tester
        .widgetList<SvgPicture>(find.byType(SvgPicture))
        .toList();
    expect(Size(umbrella.width!, umbrella.height!), const Size(40, 43));
    expect(Size(githubIcon.width!, githubIcon.height!), const Size(20, 20));
    expect(
      tester.getSize(find.byType(ProviderButton).first).width,
      WorkspaceLayout.loginWidth - WorkspaceLayout.loginPadding.horizontal,
    );
    expect(
      tester.widget<FilledButton>(github).style!.padding!.resolve({}),
      WorkspaceLayout.actionPadding,
    );
  });

  testWidgets('login card and lockup are horizontally centered', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    final controller = LoginController(
      repository,
      _Launcher(),
      (_) => fail('unexpected login'),
    );
    addTearDown(repository.events.close);
    addTearDown(controller.dispose);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final (size, centerX) in [
      (const Size(1440, 900), 720.0),
      (const Size(960, 640), 480.0),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        MaterialApp(home: LoginScreen(controller: controller)),
      );
      await tester.pumpAndSettle();

      expect(tester.getCenter(card).dx, closeTo(centerX, 1));
      expect(
        tester.getCenter(find.byType(BrandLockup)).dx,
        closeTo(centerX, 1),
      );
    }
  });

  const messages = {
    LoginFailure.denied: 'El inicio de sesión no se completó',
    LoginFailure.expired: 'El código expiró',
    LoginFailure.providerUnavailable: 'No pudimos conectar con GitHub',
    LoginFailure.secureStorageUnavailable:
        'No pudimos guardar la sesión. Desbloquea el almacén seguro e inténtalo de nuevo.',
  };

  for (final entry in messages.entries) {
    testWidgets('shows initial, awaiting authorization and ${entry.key}', (
      tester,
    ) async {
      final repository = FakeAuthRepository();
      repository.outcomes.add(LoginFailed(entry.key));
      final controller = LoginController(
        repository,
        _Launcher(),
        (_) => fail('unexpected login'),
      );
      addTearDown(repository.events.close);
      addTearDown(controller.dispose);
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(home: LoginScreen(controller: controller)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Inicia sesión para continuar'), findsOneWidget);
        expect(find.text('próximamente'), findsOneWidget);
        for (final label in ['Google', 'correo y contraseña']) {
          expect(
            tester
                .widget<OutlinedButton>(
                  find.widgetWithText(OutlinedButton, 'Continuar con $label'),
                )
                .onPressed,
            isNull,
          );
        }
        final github = find.text('Continuar con GitHub');
        await tester.ensureVisible(github);
        await tester.pumpAndSettle();
        await tester.tap(github);
        await tester.pump();
        expect(find.text('TEST-CODE'), findsOneWidget);
        expect(
          find.widgetWithText(FilledButton, 'Abrir github.com/login/device'),
          findsOneWidget,
        );
        expect(find.byTooltip('Cancelar'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.text(entry.value), findsOneWidget);
        await tester.tap(find.byTooltip('Reintentar'));
        await tester.pumpAndSettle();
        expect(find.text('Continuar con GitHub'), findsOneWidget);
      } finally {
        semantics.dispose();
      }
    });
  }
}
