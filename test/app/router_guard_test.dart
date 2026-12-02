import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge.dart'
    show AnyhowException;
import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/app/providers.dart';
import 'package:umbrella_desktop/app/router.dart';
import 'package:umbrella_desktop/modules/authentication/application/ports/url_launcher_port.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_session.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_user.dart';
import 'package:umbrella_desktop/modules/authentication/domain/enums/auth_status.dart';
import 'package:umbrella_desktop/modules/authentication/domain/repositories/auth_repository.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/datasources/core_auth_datasource.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/repositories/core_auth_repository.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/login_screen.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/projects_workspace_screen.dart';
import 'package:umbrella_desktop/src/rust/api/authentication.dart' as wire;

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_project_repository.dart';
import '../helpers/pump_app.dart';

void main() {
  test('applies every row of the auth redirect table', () {
    const paths = ['/splash', '/login', '/', '/projects/id', '/protected'];
    const expected = {
      AuthStatus.unknown: [null, '/splash', '/splash', '/splash', '/splash'],
      AuthStatus.unauthenticated: [
        '/login',
        null,
        '/login',
        '/login',
        '/login',
      ],
      AuthStatus.authenticated: ['/projects', '/projects', null, null, null],
    };
    for (final entry in expected.entries) {
      for (var i = 0; i < paths.length; i++) {
        expect(authRedirect(entry.key, paths[i]), entry.value[i]);
      }
    }
  });

  const failureMessages = {
    'denied': 'El inicio de sesión no se completó',
    'expired': 'El código expiró',
    'provider_unavailable': 'No pudimos conectar con GitHub',
    'secure_storage_unavailable': 'No pudimos guardar la sesión. Desbloquea el almacén seguro e inténtalo de nuevo.',
    'missing_github_client_id':
        'Configura UMBRELLA_GITHUB_CLIENT_ID para iniciar sesión con GitHub.',
  };
  for (final entry in failureMessages.entries) {
    testWidgets('${entry.key} leaves the guarded app on login', (tester) async {
      final core = _FailingCore(entry.key);
      await pumpApp(
        tester,
        overrides: [
          authRepositoryProvider.overrideWithValue(CoreAuthRepository(core)),
          urlLauncherProvider.overrideWithValue(_NoBrowser()),
        ],
      );
      final router = ProviderScope.containerOf(
        tester.element(find.byType(LoginScreen)),
      ).read(routerProvider);
      final delegate = router.routerDelegate;
      final visited = <String>[];
      delegate.addListener(
        () => visited.add(delegate.currentConfiguration.uri.path),
      );

      await tester.tap(find.text('Continuar con GitHub'));
      await tester.pumpAndSettle();
      if (entry.key != 'missing_github_client_id') {
        expect(find.text('Inicio de sesión simulado'), findsOneWidget);
        expect(find.text('TEST-CODE'), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        expect(core.pollCount, 0);
        await tester.tap(find.text('Simular autorización'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(core.pollCount, 1);
      } else {
        expect(core.pollCount, 0);
        expect(find.text('Abrir GitHub'), findsNothing);
      }
      expect(delegate.currentConfiguration.uri.path, '/login');
      expect(find.text(entry.value), findsOneWidget);

      router.go('/');
      await tester.pumpAndSettle();
      expect(delegate.currentConfiguration.uri.path, '/login');
      expect(visited, isNot(contains('/')));
      expect(find.text(entry.value), findsOneWidget);
      expect(core.currentCount, 0);
    });
  }

  testWidgets(
    'restores into the protected route and returns to login after expiry',
    (tester) async {
      final repository = FakeAuthRepository()
        ..session = AuthSession(
          id: 'session',
          user: const AuthUser(
            id: 'user',
            displayName: 'Octocat',
            login: 'octocat',
            providerId: 'github',
          ),
          createdAt: DateTime.utc(2026),
        );
      addTearDown(repository.events.close);
      await pumpApp(
        tester,
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          projectRepositoryProvider.overrideWithValue(
            FakeProjectRepository(() async => []),
          ),
        ],
      );
      final projectsScreen = find.byType(ProjectsWorkspaceScreen);
      expect(projectsScreen, findsOneWidget);
      final router = ProviderScope.containerOf(
        tester.element(projectsScreen),
      ).read(routerProvider);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/projects');
      expect(repository.restoreCount, 1);
      expect(repository.currentCount, greaterThan(0));
      repository.session = null;
      repository.events.add(const SessionExpired());
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/login');
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        find.text('Tu sesión expiró, vuelve a iniciar sesión'),
        findsOneWidget,
      );
    },
  );
}

class _NoBrowser implements UrlLauncherPort {
  @override
  Future<bool> open(Uri uri) async =>
      fail('Unexpected browser launch for $uri');
}

class _FailingCore extends CoreAuthDatasource {
  _FailingCore(this.reason);

  final String reason;
  int pollCount = 0;
  int currentCount = 0;

  @override
  Future<List<wire.ProviderView>> listProviders() async => const [
    wire.ProviderView(id: 'github', displayName: 'GitHub', status: 'enabled'),
  ];

  @override
  Future<wire.LoginChallengeView> beginLogin(String providerId) async {
    if (reason == 'missing_github_client_id') {
      throw AnyhowException(reason);
    }
    return const wire.LoginChallengeView(
      attemptId: 'attempt',
      kind: 'device_code',
      userCode: 'TEST-CODE',
      expiresInSecs: 300,
      pollIntervalSecs: 1,
    );
  }

  @override
  Future<wire.PollOutcomeView> pollLogin(String attemptId) async {
    pollCount++;
    return wire.PollOutcomeView(kind: 'failed', reason: reason);
  }

  @override
  Future<wire.SessionView?> restoreSession() async => null;

  @override
  Future<wire.SessionView?> currentSession() async {
    currentCount++;
    return null;
  }

  @override
  Stream<wire.SessionEventView> sessionEvents() => const Stream.empty();
}
