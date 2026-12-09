import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/modules/project_config/application/services/project_config_controller.dart';
import 'package:umbrella_desktop/modules/project_config/domain/entities/known_project.dart';
import 'package:umbrella_desktop/modules/project_config/domain/entities/project_configuration.dart';
import 'package:umbrella_desktop/modules/project_config/domain/enums/schema_compatibility_status.dart';
import 'package:umbrella_desktop/modules/project_config/domain/repositories/project_config_repository.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/project_config_screen.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/widgets/workflow_status_row.dart';

import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/app/theme/tokens.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/dialogs/local_repository_dialog.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/dialogs/publish_local_repo_dialog.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/dialogs/select_or_create_repo_dialog.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/widgets/active_project_sidebar_card.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/widgets/known_projects_section.dart';
import 'package:umbrella_desktop/app/theme/typography.dart';
import 'package:umbrella_desktop/shared/widgets/screen_header.dart';
import 'package:umbrella_desktop/shared/widgets/status_chip.dart';
import 'package:umbrella_desktop/shared/widgets/surface_card.dart';

import '../../helpers/fake_project_config_repository.dart';

/// `onPressed` del [IconButton] que contiene el tooltip encontrado por [tooltip].
VoidCallback? pressed(WidgetTester tester, Finder tooltip) => tester
    .widget<IconButton>(
      find.ancestor(of: tooltip, matching: find.byType(IconButton)),
    )
    .onPressed;

void main() {
  Future<ProjectConfigController> showScreen(
    WidgetTester tester,
    _Repository repository, {
    bool adding = false,
    String? githubProjectNodeId,
    VoidCallback? onFinish,
    VoidCallback? onCancel,
    VoidCallback? onConfigureVault,
    VoidCallback? onRemoveVault,
  }) async {
    await tester.binding.setSurfaceSize(const Size(1080, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = ProjectConfigController(repository);
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: Scaffold(
          body: ProjectConfigScreen(
            controller: controller,
            owner: 'equipo',
            addingProject: adding,
            githubProjectNodeId: githubProjectNodeId,
            onProjectAdded: onFinish ?? () {},
            onCancelSetup: onCancel ?? () {},
            onConfigureVault: onConfigureVault,
            onRemoveVault: onRemoveVault,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  for (final (location, submodule, url, label, type) in [
    (
      '.',
      false,
      null,
      '. (raíz del repositorio)',
      'Carpeta en el repositorio de especificaciones',
    ),
    (
      '.umbrella/.vault',
      false,
      null,
      '.umbrella/.vault',
      'Carpeta en el repositorio de especificaciones',
    ),
    (
      'vault',
      true,
      'https://example.org/BrewDex-Vault.git',
      'vault',
      'Submódulo · https://example.org/BrewDex-Vault.git',
    ),
  ]) {
    testWidgets(
      'muestra el Vault vinculado en $location sin referencia antigua',
      (tester) async {
        final repository = _Repository()
          ..vault = (
            location: location,
            submodule: submodule,
            repositoryUrl: url,
          );
        var opened = false;
        var removed = false;
        final controller = await showScreen(
          tester,
          repository,
          onConfigureVault: () => opened = true,
          onRemoveVault: () => removed = true,
        );
        expect(controller.configuration!.vaultRepository, isNull);
        expect(find.text(label), findsOneWidget);
        expect(find.text(type), findsOneWidget);
        expect(find.text('Vinculado'), findsAtLeastNWidgets(1));
        expect(find.text('Sin vincular'), findsNothing);
        expect(find.byTooltip('Vincular base de conocimiento'), findsNothing);
        await tester.tap(find.byTooltip('Abrir configuración del Vault'));
        await tester.tap(find.text('Quitar'));
        expect(opened, isTrue);
        expect(removed, isTrue);

        controller.editWorkflow(const [
          (name: 'Pendiente', order: 0, colorHex: null),
          (name: 'Terminado', order: 1, colorHex: null),
        ]);
        expect(await controller.saveConfiguration(), isTrue);
        expect(repository.savedConfiguration?.vault, repository.vault);
      },
    );
  }

  testWidgets('usa el ancho, las tarjetas y los botones del workspace', (
    tester,
  ) async {
    await showScreen(tester, _Repository());
    final heading = find.text('Configuración del proyecto');
    final available = 1080 - WorkspaceLayout.pagePadding.horizontal;
    final centering = available > WorkspaceLayout.maxWidth
        ? (available - WorkspaceLayout.maxWidth) / 2
        : 0;
    expect(tester.getTopLeft(heading).dx, WorkspaceLayout.headerPadding.left);
    expect(
      tester.widget<Text>(heading).style,
      BrandTypography.workspaceTitle.copyWith(
        color: tester.element(heading).palette.ink,
      ),
    );
    expect(
      find.widgetWithText(ScreenHeader, 'Configuración del proyecto'),
      findsOneWidget,
    );
    final surface = find.byType(SurfaceCard).first;
    expect(
      tester.getTopLeft(surface).dx,
      WorkspaceLayout.pagePadding.left + centering,
    );
    final card = tester.widget<Material>(
      find.descendant(of: surface, matching: find.byType(Material)).first,
    );
    final scheme = Theme.of(tester.element(surface)).colorScheme;
    expect(card.color, scheme.surface);
    expect(
      card.shape,
      RoundedRectangleBorder(
        side: BorderSide(color: scheme.outline),
        borderRadius: WorkspaceLayout.cardRadius,
      ),
    );
    final button = tester.widget<IconButton>(
      find
          .ancestor(
            of: find.byTooltip('Cambiar').first,
            matching: find.byType(IconButton),
          )
          .first,
    );
    expect(
      button.style!.shape!.resolve({}),
      const RoundedRectangleBorder(borderRadius: WorkspaceLayout.actionRadius),
    );
  });

  testWidgets('rellena la ruta seleccionada y conserva la ruta al cancelar', (
    tester,
  ) async {
    String? selection = '/repos/Umbrella Specs';
    String? inspected;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: LocalRepositoryDialog(
          pickDirectory: () async => selection,
          inspect: (path) async {
            inspected = path;
            return (
              isGitRepo: false,
              hasRemote: false,
              remote: null,
              suggestedName: '',
            );
          },
        ),
      ),
    );

    final field = find.byType(TextField);
    final browse = find.byTooltip('Buscar carpeta');
    await tester.tap(browse);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, selection);

    selection = null;
    await tester.tap(browse);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(field).controller!.text,
      '/repos/Umbrella Specs',
    );

    await tester.tap(find.byTooltip('Continuar'));
    await tester.pumpAndSettle();
    expect(inspected, '/repos/Umbrella Specs');
  });

  Future<void> openWorkflow(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Workflow'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'reordena estados y descarta el borrador conservando los colores guardados',
    (tester) async {
      final repository = _Repository();
      final controller = await showScreen(tester, repository);
      await openWorkflow(tester);

      expect(find.byType(WorkflowStatusRow), findsNWidgets(2));
      await tester.tap(find.byTooltip('Bajar').first);
      await tester.pumpAndSettle();
      expect(controller.configuration!.workflow.map((row) => row.name), [
        'Hecho',
        'Pendiente',
      ]);
      expect(controller.configuration!.workflow.first.colorHex, '#26745F');

      await tester.tap(find.byTooltip('Descartar cambios'));
      await tester.pumpAndSettle();
      expect(controller.configuration!.workflow, _Repository.statuses);
      expect(repository.saves, 0);
    },
  );

  testWidgets('valida duplicados normalizados, nombres vacíos y lista vacía', (
    tester,
  ) async {
    final repository = _Repository();
    await showScreen(tester, repository);
    await openWorkflow(tester);

    final field = find.byType(TextField).first;
    final save = find.byTooltip('Guardar cambios');
    await tester.enterText(field, '  HECHO  ');
    await tester.pump();
    expect(find.text('Hay nombres de estado repetidos.'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, '  HECHO  ');
    expect(pressed(tester, save), isNull);

    await tester.enterText(field, '  ');
    await tester.pump();
    expect(find.text('Cada estado necesita un nombre.'), findsOneWidget);
    for (var index = 0; index < 2; index++) {
      await tester.tap(find.byTooltip('Eliminar').first);
      await tester.pumpAndSettle();
    }
    expect(
      find.text('El workflow necesita al menos un estado.'),
      findsOneWidget,
    );
    expect(pressed(tester, save), isNull);
    expect(repository.savedStatuses, isNull);

    await tester.tap(find.byTooltip('Agregar estado'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' Listo ');
    await tester.pump();
    expect(repository.savedStatuses, isNull);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repository.savedStatuses!.single.name, 'Listo');
  });

  testWidgets('ofrece completar un proyecto conocido sin configuración', (
    tester,
  ) async {
    await showScreen(
      tester,
      _Repository(compatibility: SchemaCompatibilityStatus.unconfigured),
    );
    expect(find.text('Este proyecto está sin configurar'), findsOneWidget);
    expect(
      find.textContaining('equipo/actual no tiene la carpeta'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Completar configuración'));
    await tester.pumpAndSettle();
    expect(
      find.text('Elige tu repositorio de especificaciones'),
      findsOneWidget,
    );
    expect(find.text('equipo/actual'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Este proyecto está sin configurar'), findsOneWidget);
  });

  testWidgets('ToolOutdated bloquea todas las mutaciones de configuración', (
    tester,
  ) async {
    final repository = _Repository(
      compatibility: SchemaCompatibilityStatus.toolOutdated,
    );
    final controller = await showScreen(tester, repository);
    expect(
      find.text('Tu versión de Umbrella está desactualizada.'),
      findsOneWidget,
    );
    expect(pressed(tester, find.byTooltip('Cambiar').first), isNull);

    await tester.tap(find.byTooltip('Submódulos'));
    await tester.pumpAndSettle();
    expect(
      pressed(tester, find.byTooltip('Actualizar lista de módulos')),
      isNull,
    );

    await openWorkflow(tester);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).readOnly,
      isTrue,
    );
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.arrow_downward).first,
          )
          .onPressed,
      isNull,
    );
    expect(pressed(tester, find.byTooltip('Guardar cambios')), isNull);
    expect(await controller.saveConfiguration(), isFalse);
    expect(repository.savedStatuses, isNull);
  });

  testWidgets('las etiquetas de configuración tienen contraste de 4.5:1', (
    tester,
  ) async {
    await showScreen(tester, _Repository());

    void expectPillContrast(String label, {bool muted = false}) {
      final pill = find.widgetWithText(StatusChip, label);
      expect(pill, findsOneWidget);
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: pill, matching: find.byType(DecoratedBox)),
      );
      final fill = (box.decoration as BoxDecoration).color!;
      final text = tester.widget<Text>(
        find.descendant(of: pill, matching: find.text(label)),
      );
      final foreground = text.style!.color!;
      final context = tester.element(pill);
      final tone = muted ? StatusTone.neutral : StatusTone.success;
      final (ink, backgroundColor) = tone.colors(context.palette);
      expect(fill, backgroundColor);
      expect(foreground, ink);
      final background = Color.alphaBlend(fill, context.brand.surface);
      final backgroundLuminance = background.computeLuminance();
      final foregroundLuminance = foreground.computeLuminance();
      final contrast = backgroundLuminance >= foregroundLuminance
          ? (backgroundLuminance + .05) / (foregroundLuminance + .05)
          : (foregroundLuminance + .05) / (backgroundLuminance + .05);
      expect(contrast, greaterThanOrEqualTo(4.5), reason: label);
    }

    expectPillContrast('Vinculado');
    await tester.tap(find.byTooltip('Submódulos'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actualizar lista de módulos'));
    await tester.pumpAndSettle();
    expectPillContrast('1', muted: true);
    expectPillContrast('Detectado automáticamente', muted: true);
    await tester.tap(find.byTooltip('Usar como base de conocimiento'));
    await tester.pumpAndSettle();
    expectPillContrast('Base de conocimiento del proyecto', muted: true);

    await openWorkflow(tester);
    expectPillContrast('2', muted: true);

    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: Scaffold(
          body: SelectOrCreateRepoDialog(
            role: RepositoryRole.specs,
            allowCreate: false,
            loadRepositories: () async => [
              (
                repository: const RepositoryRef(
                  'equipo',
                  'actual',
                  isPrivate: true,
                ),
                linkedAs: RepositoryRole.specs,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expectPillContrast('Ya vinculado', muted: true);
  });

  testWidgets('reconoce y vincula un submódulo como Vault en el borrador', (
    tester,
  ) async {
    final repository = _Repository();
    final controller = await showScreen(tester, repository);
    final save = find.byTooltip('Guardar cambios');
    expect(pressed(tester, save), isNull);

    await tester.tap(find.byTooltip('Submódulos'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actualizar lista de módulos'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Usar como base de conocimiento'));
    await tester.pumpAndSettle();
    expect(find.text('Base de conocimiento del proyecto'), findsOneWidget);
    expect(controller.hasUnsavedChanges, isTrue);
    expect(repository.savedConfiguration, isNull);

    await openWorkflow(tester);
    await tester.enterText(find.byType(TextField).first, 'En curso');
    await tester.pumpAndSettle();
    expect(repository.savedConfiguration, isNull);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repository.saves, 1);
    expect(
      repository.savedConfiguration?.vaultRepository?.fullName,
      'equipo/vault',
    );
    expect(repository.savedConfiguration?.submodules, [_Repository.module]);
    expect(repository.savedStatuses?.first.name, 'En curso');
    expect(controller.hasUnsavedChanges, isFalse);
    expect(pressed(tester, save), isNull);

    await tester.tap(find.byTooltip('Submódulos'));
    await tester.pumpAndSettle();
    expect(find.text('Base de conocimiento del proyecto'), findsOneWidget);
  });

  testWidgets(
    'el asistente aplica el vínculo y el workflow únicamente al guardar',
    (tester) async {
      final repository = _Repository();
      var finished = false;
      final controller = await showScreen(
        tester,
        repository,
        adding: true,
        githubProjectNodeId: 'PVT_pending',
        onFinish: () => finished = true,
      );
      expect(
        find.text('Elige tu repositorio de especificaciones'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Usar este'));
      await tester.pumpAndSettle();
      expect(find.text('Elige la carpeta de destino'), findsOneWidget);
      expect(find.text(repository.destination), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      await tester.tap(find.byTooltip('Clonar repositorio'));
      await tester.pumpAndSettle();
      expect(find.text('Vincula una base de conocimiento'), findsOneWidget);
      await tester.tap(find.byTooltip('Omitir por ahora'));
      await tester.pumpAndSettle();
      expect(find.text('Revisa los submódulos'), findsOneWidget);
      await tester.tap(find.byTooltip('Continuar al workflow'));
      await tester.pumpAndSettle();
      expect(find.text('Confirma el workflow'), findsOneWidget);

      await tester.tap(find.byTooltip('Editar estados'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'En curso');
      await tester.pumpAndSettle();
      expect(controller.activeProjectId, '1');
      expect(controller.configuration?.workflow, _Repository.statuses);
      expect(repository.confirmations, 0);
      expect(repository.replacement, isNull);
      await tester.tap(find.byTooltip('Guardar configuración'));
      await tester.pumpAndSettle();
      expect(finished, isTrue);
      expect(repository.confirmations, 1);
      expect(repository.associatedNodeId, 'PVT_pending');
      expect(repository.project.localPath, repository.destination);
      expect(repository.savedStatuses?.first.name, 'En curso');
      expect(repository.savedConfiguration?.vaultRepository, isNull);
    },
  );

  testWidgets('cancelar después de crear no aplica vínculos ni guardados', (
    tester,
  ) async {
    final repository = _Repository();
    var cancelled = false;
    final controller = await showScreen(
      tester,
      repository,
      adding: true,
      onCancel: () => cancelled = true,
    );
    await tester.tap(find.byTooltip('Crear repositorio nuevo'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre del repositorio'),
      'creado',
    );
    await tester.tap(find.byTooltip('Crear repositorio'));
    await tester.pumpAndSettle();
    expect(repository.creations.single.address.fullName, 'equipo/creado');
    expect(repository.creations.single.isPrivate, isTrue);
    await tester.tap(find.byTooltip('Cancelar'));
    await tester.pumpAndSettle();
    expect(cancelled, isTrue);
    expect(controller.activeProjectId, '1');
    expect(controller.projects.map((project) => project.id), ['1']);
    expect(repository.confirmations, 0);
    expect(repository.replacement, isNull);
    expect(repository.savedConfiguration, isNull);
  });

  testWidgets(
    'cancelar el clonado mantiene el destino y no registra el proyecto',
    (tester) async {
      final repository = _Repository()..pendingClone = Completer<String>();
      await showScreen(tester, repository, adding: true);
      await tester.tap(find.byTooltip('Usar este'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Clonar repositorio'));
      await tester.pump();
      expect(find.byTooltip('Cancelar clonado'), findsOneWidget);
      await tester.tap(find.byTooltip('Cancelar clonado'));
      await tester.pumpAndSettle();
      expect(find.text('Se canceló el clonado'), findsOneWidget);
      expect(find.byTooltip('Clonar repositorio'), findsOneWidget);
      expect(repository.confirmations, 0);
    },
  );

  testWidgets('reutilizar con submódulos permite continuar tras un fallo', (
    tester,
  ) async {
    final repository = _Repository()
      ..reuseClone = true
      ..pendingClone = Completer<String>()
      ..failedSubmodule = 'No se pudo inicializar el submódulo «Vault».';
    await showScreen(tester, repository, adding: true);
    await tester.tap(find.byTooltip('Usar este'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Clonar repositorio'));
    await tester.pumpAndSettle();
    expect(repository.reusedWithSubmodules, isFalse);
    await tester.tap(find.byTooltip('Usar esta carpeta'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(repository.reusedWithSubmodules, isTrue);
    expect(find.text(repository.failedSubmodule!), findsOneWidget);
    expect(find.byTooltip('Cancelar clonado'), findsOneWidget);
    await tester.tap(find.byTooltip('Continuar sin el submódulo'));
    await tester.pumpAndSettle();
    expect(find.text('Vincula una base de conocimiento'), findsOneWidget);
    expect(repository.confirmations, 0);
  });

  testWidgets('crear permite reintentar la carga y elegir una organización', (
    tester,
  ) async {
    final pending = Completer<List<String>>();
    var requests = 0;
    RepositoryDraft? submitted;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepositoryDraftDialog(
            title: 'Crear repositorio',
            confirmLabel: 'Crear',
            suggestedName: 'nuevo',
            loadOwners: () => ++requests == 1
                ? pending.future
                : Future.value(['cuenta', 'organizacion']),
            submit: (_, draft) async {
              submitted = draft;
              return null;
            },
          ),
        ),
      ),
    );
    final confirm = find.byTooltip('Crear');
    expect(pressed(tester, confirm), isNull);
    pending.completeError(StateError('No se pudieron cargar los propietarios'));
    await tester.pumpAndSettle();
    expect(pressed(tester, confirm), isNull);
    await tester.tap(find.byTooltip('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('cuenta (tu cuenta)'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('organizacion').last);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(submitted?.address.fullName, 'organizacion/nuevo');
  });

  testWidgets('publicar desde el asistente conserva el remoto al cancelar', (
    tester,
  ) async {
    final repository = _Repository();
    var cancelled = false;
    final controller = await showScreen(
      tester,
      repository,
      adding: true,
      onCancel: () => cancelled = true,
    );
    await tester.tap(find.byTooltip('Usar una carpeta local'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '/repos/Local');
    await tester.tap(find.byTooltip('Continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('equipo (tu cuenta)'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('organizacion').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Publicar repositorio'));
    await tester.pumpAndSettle();
    expect(find.text('Vincula una base de conocimiento'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancelar'));
    await tester.pumpAndSettle();
    expect(cancelled, isTrue);
    expect(repository.publications.single, (
      path: '/repos/Local',
      fullName: 'organizacion/Local',
      isPrivate: true,
    ));
    expect(controller.activeProjectId, '1');
    expect(repository.confirmations, 0);
    expect(repository.replacement, isNull);
  });

  testWidgets('Agregados muestra carga, error recuperable y vacío', (
    tester,
  ) async {
    final repository = _FailingProjectConfigRepository();
    final controller = ProjectConfigController(repository);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KnownProjectsSection(controller: controller, onSelect: (_) {}),
        ),
      ),
    );
    final loading = find.byType(LinearProgressIndicator);
    expect(loading, findsOneWidget);
    final progress = tester.widget<LinearProgressIndicator>(loading);
    expect(progress.minHeight, WorkspaceLayout.progressHeight);
    expect(progress.semanticsLabel, 'Cargando proyectos Umbrella');

    await controller.load();
    await tester.pumpAndSettle();
    expect(loading, findsNothing);
    expect(
      find.text('No pudimos cargar tus proyectos Umbrella.'),
      findsOneWidget,
    );
    expect(
      find.textContaining(_FailingProjectConfigRepository.failure),
      findsNothing,
    );

    repository.fail = false;
    await tester.tap(find.byTooltip('Reintentar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Aún no tienes proyectos Umbrella agregados'),
      findsOneWidget,
    );
    expect(find.byTooltip('Reintentar'), findsNothing);
  });

  testWidgets(
    'la tarjeta lateral muestra un error legible sin detalles técnicos',
    (tester) async {
      final controller = ProjectConfigController(
        _FailingProjectConfigRepository(),
      );
      addTearDown(controller.dispose);
      await controller.load();
      expect(
        controller.error,
        contains(_FailingProjectConfigRepository.failure),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme,
          home: Scaffold(
            backgroundColor: BrandColors.workspaceSurface,
            body: ActiveProjectSidebarCard(
              controller: controller,
              onSelect: controller.switchProject,
              onAdd: () {},
            ),
          ),
        ),
      );

      expect(
        find.textContaining(_FailingProjectConfigRepository.failure),
        findsNothing,
      );
      final message = find.text('No pudimos cargar tus proyectos Umbrella.');
      expect(message, findsOneWidget);
      final foreground = tester.widget<Text>(message).style!.color!;
      final background = BrandColors.workspaceSurface.computeLuminance();
      final luminance = foreground.computeLuminance();
      final contrast = background >= luminance
          ? (background + 0.05) / (luminance + 0.05)
          : (luminance + 0.05) / (background + 0.05);
      expect(contrast, greaterThanOrEqualTo(4.5));
    },
  );

  testWidgets(
    'el selector marca solo las lecturas confirmadas como sin configurar',
    (tester) async {
      final repository = _Repository()..otherProjects = true;
      final controller = ProjectConfigController(repository);
      addTearDown(controller.dispose);
      await controller.load();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ActiveProjectSidebarCard(
              controller: controller,
              onSelect: controller.switchProject,
              onAdd: () {},
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('Cambiar de proyecto'));
      await tester.pumpAndSettle();
      expect(find.text('sin-ajustes'), findsOneWidget);
      expect(find.text('equipo · sin configurar'), findsOneWidget);
      expect(find.text('inaccesible'), findsOneWidget);
      expect(find.text('otro-equipo'), findsOneWidget);
      await tester.tap(find.text('sin-ajustes'));
      await tester.pumpAndSettle();
      expect(controller.activeProjectId, 'unconfigured');
    },
  );

  testWidgets(
    'reintenta la publicación con la misma carpeta y el mismo destino',
    (tester) async {
      final repository = _Repository();
      await showScreen(tester, repository);

      await tester.tap(find.byTooltip('Vincular carpeta local'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '/repos/Local');
      await tester.tap(find.byTooltip('Continuar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Sin remoto de GitHub'), findsOneWidget);
      await tester.tap(find.byTooltip('Continuar'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Publicar y vincular'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Cambiar').last);
      await tester.pumpAndSettle();
      expect(find.text('No se pudo publicar la carpeta'), findsOneWidget);
      await tester.tap(find.byTooltip('Reintentar'));
      await tester.pumpAndSettle();
      expect(repository.publications, [
        (path: '/repos/Local', fullName: 'equipo/Local', isPrivate: true),
        (path: '/repos/Local', fullName: 'equipo/Local', isPrivate: true),
      ]);
      expect(find.text('No se pudo publicar la carpeta'), findsNothing);
    },
  );

  testWidgets('reemplazar compara repositorios y solo aplica tras confirmar', (
    tester,
  ) async {
    final repository = _Repository();
    await showScreen(tester, repository);

    Future<void> selectReplacement() async {
      await tester.tap(find.byTooltip('Cambiar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('equipo/nuevo'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Continuar'));
      await tester.pumpAndSettle();
    }

    await selectReplacement();
    expect(
      find.text('Cambiar repositorio de especificaciones'),
      findsOneWidget,
    );
    expect(find.text('Actual'), findsOneWidget);
    expect(find.text('Nuevo'), findsOneWidget);
    expect(find.textContaining('dejará de ser accesible'), findsOneWidget);
    expect(repository.replacement, isNull);

    await tester.tap(find.byTooltip('Cancelar'));
    await tester.pumpAndSettle();
    expect(repository.replacement, isNull);

    await selectReplacement();
    await tester.tap(find.byTooltip('Cambiar').last);
    await tester.pumpAndSettle();
    expect(repository.replacement?.fullName, 'equipo/nuevo');
  });
}

class _FailingProjectConfigRepository extends FakeProjectConfigRepository {
  static const failure = 'flutter_rust_bridge has not been initialized';
  bool fail = true;

  @override
  Future<KnownProjects> listKnownProjects() async {
    if (fail) throw StateError(failure);
    return super.listKnownProjects();
  }
}

class _Repository implements ProjectConfigRepository {
  _Repository({this.compatibility = SchemaCompatibilityStatus.upToDate});

  static const statuses = [
    (name: 'Pendiente', order: 0, colorHex: '#3D5AC0'),
    (name: 'Hecho', order: 1, colorHex: '#26745F'),
  ];
  static const module = (
    name: 'Umbrella Vault',
    path: 'Umbrella-Vault',
    url: 'git@github.com:Equipo/VAULT.git',
  );

  final SchemaCompatibilityStatus compatibility;
  ProjectConfiguration? savedConfiguration;
  VaultLink? vault;
  List<WorkflowStatus>? get savedStatuses => savedConfiguration?.workflow;
  int saves = 0;
  int confirmations = 0;
  String? associatedNodeId;
  Completer<String>? pendingClone;
  bool reuseClone = false;
  bool reusedWithSubmodules = false;
  String? failedSubmodule;
  String get destination => '$_parent${_separator}nuevo';
  static const _parent = '/repos';
  static const _separator = '/';
  bool otherProjects = false;
  final creations = <RepositoryDraft>[];
  RepositoryAddress? replacement;
  final publications = <({String path, String fullName, bool isPrivate})>[];
  KnownProject project = const KnownProject(
    id: '1',
    owner: 'equipo',
    name: 'actual',
    isActive: true,
  );

  ProjectConfiguration get configuration =>
      savedConfiguration ??
      ProjectConfiguration(
        schemaVersion: compatibility == SchemaCompatibilityStatus.toolOutdated
            ? 2
            : 1,
        specsRepository: RepositoryRef(
          project.owner,
          project.name,
          isPrivate: true,
        ),
        workflow: statuses,
        vault: vault,
      );

  ProjectChange get change => (
    project: project,
    configuration: configuration,
    compatibility: compatibility,
    localSyncWarning: null,
  );

  @override
  Future<KnownProjects> listKnownProjects() async => (
    projects: [
      project,
      if (otherProjects) ...const [
        KnownProject(id: 'unconfigured', owner: 'equipo', name: 'sin-ajustes'),
        KnownProject(id: 'failed', owner: 'otro-equipo', name: 'inaccesible'),
      ],
    ],
    activeProjectId: project.id,
  );

  @override
  Future<ProjectChange> switchActiveProject(String id) async => (
    project: const KnownProject(
      id: 'unconfigured',
      owner: 'equipo',
      name: 'sin-ajustes',
      isActive: true,
    ),
    configuration: null,
    compatibility: SchemaCompatibilityStatus.unconfigured,
    localSyncWarning: null,
  );

  @override
  Future<LoadedProjectConfiguration> loadProjectConfiguration(String id) async {
    if (id == 'failed') throw StateError('Error de lectura');
    final status = id == 'unconfigured'
        ? SchemaCompatibilityStatus.unconfigured
        : compatibility;
    return (
      configuration: status == SchemaCompatibilityStatus.unconfigured
          ? null
          : configuration,
      compatibility: status,
      currentSchemaVersion: 1,
    );
  }

  @override
  Future<List<String>> listDestinationOwners() async => [
    'equipo',
    'organizacion',
  ];

  @override
  Future<RepositoryRef> createSetupRepository(
    RepositoryRole role,
    RepositoryDraft draft,
  ) async {
    creations.add(draft);
    return RepositoryRef(
      draft.address.owner,
      draft.address.name,
      isPrivate: draft.isPrivate,
      origin: RepositoryOrigin.createdRemote,
    );
  }

  @override
  Future<RepositoryRef> publishSetupRepository(
    RepositoryRole role,
    String path,
    RepositoryDraft draft,
  ) async {
    publications.add((
      path: path,
      fullName: draft.address.fullName,
      isPrivate: draft.isPrivate,
    ));
    return RepositoryRef(
      draft.address.owner,
      draft.address.name,
      isPrivate: draft.isPrivate,
      origin: RepositoryOrigin.publishedFromLocal,
    );
  }

  @override
  Future<ProjectConfiguration> previewSetup(RepositoryAddress specs) async =>
      ProjectConfiguration(
        schemaVersion: 1,
        specsRepository: RepositoryRef(
          specs.owner,
          specs.name,
          isPrivate: true,
        ),
        workflow: statuses,
      );

  @override
  Future<String?> lastCloneParent() async => _parent;

  @override
  Future<List<RecognizedSubmodule>> previewLocalSubmodules(String path) async =>
      [module];

  @override
  Future<String?> inspectCloneDestination(
    RepositoryAddress specs,
    String parent,
    String folder,
  ) async => reuseClone ? destination : null;

  @override
  RepositoryClone cloneSpecs(
    RepositoryAddress specs,
    String parent,
    String folder, {
    required bool submodules,
    bool reuseExisting = false,
  }) {
    reusedWithSubmodules = reuseExisting && submodules;
    return (
      result: pendingClone?.future ?? Future.value(destination),
      cancel: () {
        final pending = pendingClone;
        if (pending != null && !pending.isCompleted) {
          pending.completeError(
            const ProjectConfigFailure('Se canceló el clonado'),
          );
        }
      },
      progress: () => 30,
      submoduleFailure: () => failedSubmodule,
      skipSubmodule: () {
        failedSubmodule = null;
        pendingClone!.complete(destination);
      },
    );
  }

  @override
  Future<ProjectChange> confirmSetup(
    ProjectConfiguration draft,
    String? localPath, {
    String? githubProjectNodeId,
  }) async {
    confirmations++;
    associatedNodeId = githubProjectNodeId;
    project = KnownProject(
      id: '2',
      owner: draft.specsRepository.owner,
      name: draft.specsRepository.name,
      isActive: true,
      localPath: localPath,
    );
    return saveConfiguration(project.id, draft);
  }

  @override
  Future<List<AdminRepository>> listAdminRepositories({String? search}) async =>
      [
        (
          repository: const RepositoryRef('equipo', 'nuevo', isPrivate: true),
          linkedAs: null,
        ),
      ];

  @override
  Future<List<RecognizedSubmodule>> rescanSubmodules(String id) async => [
    module,
  ];

  @override
  Future<ProjectChange> linkSubmoduleAsVault(
    String id,
    RepositoryAddress address,
  ) async => (
    project: project,
    configuration: configuration.edit(
      vaultRepository: const RepositoryRef('equipo', 'vault', isPrivate: true),
    ),
    compatibility: compatibility,
    localSyncWarning: null,
  );

  @override
  Future<ProjectChange> saveConfiguration(
    String id,
    ProjectConfiguration draft,
  ) async {
    saves++;
    savedConfiguration = draft.edit(
      vaultRepository: draft.vaultRepository,
      workflow: [
        for (final status in draft.workflow)
          (
            name: status.name.trim(),
            order: status.order,
            colorHex: status.colorHex,
          ),
      ],
    );
    return change;
  }

  @override
  Future<ProjectChange> replaceRepository(
    RepositoryRole role,
    RepositoryAddress? address,
  ) async {
    replacement = address;
    project = KnownProject(
      id: '2',
      owner: address!.owner,
      name: address.name,
      isActive: true,
    );
    return change;
  }

  @override
  Future<ProjectChange> linkRepository(
    RepositoryRole role,
    RepositoryAddress address,
  ) async => replaceRepository(role, address);

  @override
  Future<LocalRepository> inspectLocalRepository(String path) async =>
      (isGitRepo: true, hasRemote: false, remote: null, suggestedName: 'Local');

  @override
  Future<ProjectChange> publishLocalRepository(
    RepositoryRole role,
    String path,
    RepositoryDraft draft,
  ) async {
    publications.add((
      path: path,
      fullName: draft.address.fullName,
      isPrivate: draft.isPrivate,
    ));
    if (publications.length == 1) throw StateError('Publicación interrumpida');
    return replaceRepository(role, draft.address);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
