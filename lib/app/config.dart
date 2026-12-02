import '../src/rust/api/core.dart';

CoreConfigInput readCoreConfig() => const CoreConfigInput(
  githubClientId: String.fromEnvironment('UMBRELLA_GITHUB_CLIENT_ID'),
  providerMode: String.fromEnvironment(
    'UMBRELLA_PROVIDER_MODE',
    defaultValue: 'real',
  ),
  mockProjects: String.fromEnvironment(
    'UMBRELLA_MOCK_PROJECTS',
    defaultValue: 'default',
  ),
);
