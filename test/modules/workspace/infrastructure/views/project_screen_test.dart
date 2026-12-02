import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/app/providers.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_session.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_user.dart';
import 'package:umbrella_desktop/modules/authentication/domain/repositories/auth_repository.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/login_screen.dart';
import 'package:umbrella_desktop/modules/workspace/application/services/workspace_controller.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project_group.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/project_status.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/home_screen.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/widgets/project_tile.dart';
import 'package:umbrella_desktop/modules/workspace/infrastructure/views/project_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/fake_project_repository.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  testWidgets('opens a project, restores the full list and handles unknown IDs and expiry', (
    tester,
  ) async {
    final auth = FakeAuthRepository()
      ..session = AuthSession(
        id: 'session',
        user: const AuthUser(id: 'user', displayName: 'Alex', providerId: 'github'),
        createdAt: DateTime.utc(2026),
      );
    addTearDown(auth.events.close);
    final projects = FakeProjectRepository(() async => [
      ProjectGroup('group', 'Grupo', [
        Project('one', 'Primer proyecto', '', DateTime.utc(2026), ProjectStatus.active),
        Project('two', 'Segundo proyecto', 'Descripción del proyecto',
          DateTime(2025, 1, 2), ProjectStatus.paused),
      ]),
    ]);
    await pumpApp(tester, overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      projectRepositoryProvider.overrideWithValue(projects),
    ]);
    final workspace = tester.widget<HomeScreen>(find.byType(HomeScreen)).controller;
    expect(projects.listCalls, 1);
    final router = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    ).read(routerProvider);
    final second = find.byWidgetPredicate(
      (widget) => widget is ProjectTile && widget.project.id == 'two',
    );

    await tester.tap(second);
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/projects/two');
    expect(tester.widget<ProjectScreen>(find.byType(ProjectScreen)).workspace, same(workspace));
    expect(projects.listCalls, 1);
    expect(tester.widget<ProjectTile>(second).selected, isTrue);
    expect(find.text('Descripción del proyecto'), findsOneWidget);
    expect(find.text('Estado: En pausa'), findsOneWidget);
    expect(find.text('Última actividad: 02/01/2025'), findsOneWidget);

    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/');
    expect(tester.widget<HomeScreen>(find.byType(HomeScreen)).controller, same(workspace));
    expect(projects.listCalls, 1);
    expect(find.byType(ProjectTile), findsNWidgets(2));
    expect(find.text('Hola, Alex'), findsOneWidget);

    router.go('/projects/missing');
    await tester.pumpAndSettle();
    expect(find.text('Proyecto no encontrado'), findsOneWidget);
    await tester.tap(find.text('Ir a Inicio'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    router.go('/projects/two');
    await tester.pumpAndSettle();
    expect(find.text('Descripción del proyecto'), findsOneWidget);
    auth.session = null;
    auth.events.add(const SessionExpired());
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/login');
    router.go('/projects/two');
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/login');
    expect(projects.listCalls, 1);
    expect(() => workspace.addListener(() {}), throwsFlutterError);

    auth.simulated = true;
    auth.outcomes.add(LoginAuthenticated(AuthSession(
      id: 'new-session',
      user: const AuthUser(id: 'user', displayName: 'Alex', providerId: 'github'),
      createdAt: DateTime.utc(2026),
    )));
    final login = tester.widget<LoginScreen>(find.byType(LoginScreen)).controller;
    await login.start('github');
    login.simulateAuthorization();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(tester.widget<HomeScreen>(find.byType(HomeScreen)).controller, isNot(same(workspace)));
    expect(projects.listCalls, 2);
  });

  testWidgets('retries a sidebar query independently of the project detail', (tester) async {
    var loads = 0;
    final fixture = FakeProjectRepository(() async {
      return [ProjectGroup('group', 'Grupo', [
        Project('one', 'Primer proyecto', '', DateTime(2026), ProjectStatus.active),
      ])];
    });
    final workspace = WorkspaceController(FakeProjectRepository(() async {
      if (++loads == 1) throw StateError('sidebar unavailable');
      return fixture.load();
    }));
    addTearDown(workspace.dispose);
    await workspace.load();
    await tester.pumpWidget(MaterialApp(home: ProjectScreen(
      projectId: 'one',
      repository: fixture,
      workspace: workspace,
      footer: const SizedBox.shrink(),
      onUnauthenticated: () => fail('Unexpected unauthenticated'),
      onHome: () {},
      onSearch: () {},
      onProject: (_) {},
    )));
    await tester.pumpAndSettle();
    expect(find.text('No pudimos cargar tus proyectos'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.byType(ProjectTile), findsOneWidget);
    expect(loads, 2);
  });
}
