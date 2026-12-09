@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/app/providers.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_session.dart';
import 'package:umbrella_desktop/modules/authentication/domain/entities/auth_user.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project.dart';
import 'package:umbrella_desktop/modules/workspace/domain/entities/project_group.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/availability.dart';
import 'package:umbrella_desktop/modules/workspace/domain/enums/project_status.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_project_config_repository.dart';
import '../helpers/fake_project_repository.dart';
import 'golden_setup.dart';

List<ProjectGroup> _mockGroups() {
  final groups = <String, List<String>>{
    'Umbrella-Specification': [
      'Login y gestión de sesión',
      'Plan de arquitectura del workspace',
      'Base de conocimiento del Vault',
      'Documentación API Gateway',
    ],
    'Umbrella Vault': [
      'Módulo identidad visual',
      'Sincronización de submódulos',
    ],
    'Sin carpeta': ['Exportar historial de sesión', 'Notas de onboarding'],
  };
  return [
    for (final entry in groups.entries)
      ProjectGroup(
        entry.key == 'Sin carpeta' ? 'ungrouped' : entry.key,
        entry.key,
        [
          for (final (index, name) in entry.value.indexed)
            Project(
              name,
              name,
              '',
              DateTime.utc(2026, 11, 8 - index),
              ProjectStatus.pendienteDeAgregar,
              owner: 'umbrella',
              number: index + 1,
              visibility: ProjectVisibility.publico,
              htmlUrl: 'https://github.com/umbrella/projects/${index + 1}',
              availability: Availability.disponible,
            ),
        ],
        ungrouped: entry.key == 'Sin carpeta',
      ),
  ];
}

void main() {
  setUpAll(loadBrandFonts);

  for (final empty in [false, true]) {
    final state = empty ? 'empty' : 'projects';
    testWidgets('proyectos ($state) a 1440 × 900', (tester) async {
      final auth = FakeAuthRepository()
        ..session = AuthSession(
          id: 'session',
          user: const AuthUser(
            id: 'user',
            displayName: 'Nelson',
            login: 'usuario-prueba',
            providerId: 'github',
          ),
          createdAt: DateTime.utc(2026),
        );
      addTearDown(auth.events.close);
      await pumpGoldenApp(tester, [
        authRepositoryProvider.overrideWithValue(auth),
        projectConfigRepositoryProvider.overrideWithValue(
          FakeProjectConfigRepository(),
        ),
        projectRepositoryProvider.overrideWithValue(
          FakeProjectRepository(() async => empty ? [] : _mockGroups()),
        ),
      ]);

      expect(
        empty
            ? find.text('Crea un proyecto en GitHub para empezar.')
            : find.text('Login y gestión de sesión'),
        empty ? findsOneWidget : findsWidgets,
      );
      await expectLater(
        find.byKey(goldenWindowKey),
        matchesGoldenFile('projects_screen_$state.png'),
      );
    });
  }

  testWidgets('diálogo crear proyecto a 1440 × 900', (tester) async {
    final auth = FakeAuthRepository()
      ..session = AuthSession(
        id: 'session',
        user: const AuthUser(
          id: 'user',
          displayName: 'Nelson',
          login: 'usuario-prueba',
          providerId: 'github',
        ),
        createdAt: DateTime.utc(2026),
      );
    addTearDown(auth.events.close);
    await pumpGoldenApp(tester, [
      authRepositoryProvider.overrideWithValue(auth),
      projectConfigRepositoryProvider.overrideWithValue(
        FakeProjectConfigRepository(),
      ),
      projectRepositoryProvider.overrideWithValue(
        FakeProjectRepository(() async => _mockGroups()),
      ),
    ]);
    await tester.tap(find.text('Crear proyecto nuevo'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(goldenWindowKey),
      matchesGoldenFile('projects_create_dialog.png'),
    );
  });
}
