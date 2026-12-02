import 'dart:io';

import 'package:flutter/foundation.dart';

import '../src/rust/api/core.dart';

// Client ID público de la OAuth App "Umbrella Projects" con Device Flow habilitado.
const umbrellaGithubClientId = 'Ov23libLjALdhAipCwWI';
const _githubClientIdKey = 'UMBRELLA_GITHUB_CLIENT_ID';

String resolveGithubClientId({
  required String dartDefine,
  required String? runtimeEnvironment,
  bool debugMode = kDebugMode,
  String embeddedDefault = umbrellaGithubClientId,
}) {
  final buildValue = dartDefine.trim();
  if (buildValue.isNotEmpty) return buildValue;
  final runtimeValue = debugMode ? runtimeEnvironment?.trim() ?? '' : '';
  return runtimeValue.isNotEmpty ? runtimeValue : embeddedDefault.trim();
}

CoreConfigInput readCoreConfig() => CoreConfigInput(
  githubClientId: resolveGithubClientId(
    dartDefine: const String.fromEnvironment(_githubClientIdKey),
    runtimeEnvironment: kDebugMode
        ? Platform.environment[_githubClientIdKey]
        : null,
  ),
  fakeScenario: const String.fromEnvironment(
    'UMBRELLA_FAKE_SCENARIO',
    defaultValue: 'success',
  ),
  providerMode: const String.fromEnvironment(
    'UMBRELLA_PROVIDER_MODE',
    defaultValue: 'real',
  ),
  mockProjects: const String.fromEnvironment(
    'UMBRELLA_MOCK_PROJECTS',
    defaultValue: 'default',
  ),
);
