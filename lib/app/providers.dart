import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../modules/agent_chat/infrastructure/core_chat_gateway.dart';
import '../modules/authentication/application/ports/url_launcher_port.dart';
import '../modules/authentication/application/services/auth_controller.dart';
import '../modules/authentication/application/services/login_controller.dart';
import '../modules/authentication/domain/repositories/auth_repository.dart';
import '../modules/authentication/infrastructure/adapters/system_url_launcher.dart';
import '../modules/authentication/infrastructure/datasources/core_auth_datasource.dart';
import '../modules/authentication/infrastructure/repositories/core_auth_repository.dart';
import '../modules/knowledge_vault/infrastructure/core_vault_gateway.dart';
import '../modules/project_config/domain/repositories/project_config_repository.dart';
import '../modules/project_config/infrastructure/repositories/core_project_config_repository.dart';
import '../modules/workspace/domain/repositories/project_repository.dart';
import '../modules/workspace/infrastructure/datasources/core_workspace_datasource.dart';
import '../modules/workspace/infrastructure/repositories/core_project_repository.dart';
import '../shared/system_notifier.dart';
import 'router.dart';

final urlLauncherProvider = Provider<UrlLauncherPort>(
  (ref) => const SystemUrlLauncher(),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => const CoreAuthRepository(CoreAuthDatasource()),
);

final projectRepositoryProvider = Provider<ProjectRepository>(
  (ref) => const CoreProjectRepository(CoreWorkspaceDatasource()),
);

final projectConfigRepositoryProvider = Provider<ProjectConfigRepository>(
  (ref) => const CoreProjectConfigRepository(),
);

final chatGatewayProvider = Provider<CoreChatGateway>(
  (ref) => const CoreChatGateway(),
);

final vaultGatewayProvider = Provider<CoreVaultGateway>(
  (ref) => const CoreVaultGateway(),
);

final systemNotifierProvider = Provider<SystemNotifier>(
  (ref) => LocalSystemNotifier(),
);

final routerProvider = Provider((ref) {
  final repository = ref.watch(authRepositoryProvider);
  final auth = AuthController(repository);
  final login = LoginController(
    repository,
    ref.watch(urlLauncherProvider),
    (outcome) => auth.authenticated(outcome.session),
  );
  final router = createRouter(
    auth,
    login,
    ref.watch(projectRepositoryProvider),
    projectConfig: ref.watch(projectConfigRepositoryProvider),
    chatGateway: ref.watch(chatGatewayProvider),
    vaultGateway: ref.watch(vaultGatewayProvider),
    notifier: ref.watch(systemNotifierProvider),
  );
  ref.onDispose(router.dispose);
  ref.onDispose(login.dispose);
  ref.onDispose(auth.dispose);
  return router;
});
