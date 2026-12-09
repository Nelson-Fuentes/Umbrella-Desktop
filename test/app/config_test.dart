import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/app/config.dart';

void main() {
  test(
    'a nonblank Dart define takes precedence over runtime and embedded IDs',
    () {
      expect(
        resolveGithubClientId(
          dartDefine: ' build-id ',
          runtimeEnvironment: 'runtime-id',
          embeddedDefault: 'embedded-id',
        ),
        'build-id',
      );
    },
  );

  test('a nonblank runtime ID takes precedence over the embedded ID', () {
    expect(
      resolveGithubClientId(
        dartDefine: ' ',
        runtimeEnvironment: ' runtime-id ',
        debugMode: true,
        embeddedDefault: 'embedded-id',
      ),
      'runtime-id',
    );
  });

  test(
    'release uses the embedded OAuth App ID unless overridden at build time',
    () {
      expect(
        resolveGithubClientId(
          dartDefine: '',
          runtimeEnvironment: 'runtime-id',
          debugMode: false,
        ),
        umbrellaGithubClientId,
      );
      expect(
        resolveGithubClientId(
          dartDefine: 'build-id',
          runtimeEnvironment: 'runtime-id',
          debugMode: false,
        ),
        'build-id',
      );
    },
  );

  test(
    'falls back to the embedded ID or leaves it empty for Core validation',
    () {
      expect(
        resolveGithubClientId(
          dartDefine: '',
          runtimeEnvironment: ' ',
          embeddedDefault: ' embedded-id ',
        ),
        'embedded-id',
      );
      expect(
        resolveGithubClientId(
          dartDefine: '',
          runtimeEnvironment: null,
          embeddedDefault: '',
        ),
        isEmpty,
      );
    },
  );

  test('uses the bundled Client ID without overrides', () {
    expect(umbrellaGithubClientId, isNotEmpty);
    expect(
      resolveGithubClientId(dartDefine: '', runtimeEnvironment: null),
      umbrellaGithubClientId,
    );
  });
}
