import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/app.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/modules/agent_chat/infrastructure/views/chat_screen.dart';
import 'package:umbrella_desktop/modules/authentication/infrastructure/views/widgets/user_menu.dart';
import 'package:umbrella_desktop/modules/project_config/application/services/project_config_controller.dart';
import 'package:umbrella_desktop/modules/project_config/domain/entities/known_project.dart';
import 'package:umbrella_desktop/modules/project_config/domain/entities/project_configuration.dart';
import 'package:umbrella_desktop/modules/project_config/domain/enums/schema_compatibility_status.dart';
import 'package:umbrella_desktop/modules/project_config/domain/repositories/project_config_repository.dart';
import 'package:umbrella_desktop/modules/project_config/infrastructure/views/widgets/active_project_sidebar_card.dart';
import 'package:umbrella_desktop/shared/widgets/sidebar_navigation.dart';
import 'package:umbrella_desktop/shared/widgets/workspace_shell.dart';

Future<void> loadBrandFonts() async {
  for (final family in ['Inter', 'Outfit']) {
    await (FontLoader(
      family,
    )..addFont(rootBundle.load('assets/fonts/$family-Variable.ttf'))).load();
  }
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  await (FontLoader('Liberation Mono')
        ..addFont(rootBundle.load('assets/fonts/LiberationMono-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/LiberationMono-Bold.ttf')))
      .load();
}

const goldenWindowKey = ValueKey('golden-window');

class GoldenChatShell extends StatefulWidget {
  const GoldenChatShell({super.key, required this.buildChat, this.footer});

  final ChatScreen Function(void Function(ChatScreenState, bool) connect)
  buildChat;
  final Widget? footer;

  @override
  State<GoldenChatShell> createState() => _GoldenChatShellState();
}

class _GoldenChatShellState extends State<GoldenChatShell> {
  late final _projectConfig = ProjectConfigController(
    _GoldenProjectConfigRepository(),
  );
  ChatScreenState? _chat;
  bool _dark = false;

  @override
  void initState() {
    super.initState();
    unawaited(_projectConfig.load());
  }

  @override
  void dispose() {
    _projectConfig.dispose();
    super.dispose();
  }

  void _connect(ChatScreenState chat, bool connected) {
    if (!mounted) return;
    setState(() => _chat = connected ? chat : null);
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: _dark ? darkAppTheme : appTheme,
    child: WorkspaceShell(
      sidebar: ListenableBuilder(
        listenable: _chat?.sidebarChanges ?? const AlwaysStoppedAnimation(0),
        builder: (context, _) => ProjectSidebar(
          selected: SidebarSection.chat,
          project: ActiveProjectSidebarCard(
            controller: _projectConfig,
            onAdd: () {},
            onSelect: (_) {},
          ),
          footer:
              widget.footer ??
              UserMenu(
                displayName: 'Nelson',
                providerName: Future.value('GitHub'),
                onLogout: () async {},
              ),
          history: _chat?.sidebarHistory,
          onNewSession: _chat?.newSessionAction,
          onSearch: _chat?.searchAction,
          onTheme: () => setState(() => _dark = !_dark),
          onOverview: () {},
          onConfiguration: () {},
          onProjects: () {},
        ),
      ),
      child: widget.buildChat(_connect),
    ),
  );
}

class _GoldenProjectConfigRepository implements ProjectConfigRepository {
  @override
  Future<KnownProjects> listKnownProjects() async => (
    projects: const [
      KnownProject(
        id: 'umbrella',
        owner: 'equipo',
        name: 'Umbrella-Specification',
        isActive: true,
      ),
    ],
    activeProjectId: 'umbrella',
  );

  @override
  Future<LoadedProjectConfiguration> loadProjectConfiguration(
    String id,
  ) async => (
    configuration: null,
    compatibility: SchemaCompatibilityStatus.upToDate,
    currentSchemaVersion: 1,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> pumpGoldenApp(
  WidgetTester tester,
  List<Override> overrides,
) async {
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
