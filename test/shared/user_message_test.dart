import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/domain/vault_failure.dart';
import 'package:umbrella_desktop/modules/project_config/domain/repositories/project_config_repository.dart';
import 'package:umbrella_desktop/shared/errors/user_message.dart';

void main() {
  test('limpia el envoltorio de Core y conserva la primera línea', () {
    expect(
      userMessage(
        AnyhowException(
          'AnyhowException(Exception: Vault no disponible\nDetalle técnico)',
        ),
      ),
      'Vault no disponible',
    );
    expect(
      userMessage(
        const ProjectConfigFailure(
          'Bad state: Sin conexión\r\nDetalle técnico',
        ),
      ),
      'Sin conexión',
    );
  });

  test('oculta los detalles de errores inesperados', () {
    final Object value = 1;
    try {
      value as String;
      fail('Se esperaba un TypeError');
    } on TypeError catch (error) {
      expect(userMessage(error), 'No se pudo completar la operación.');
    }
    for (final error in [
      Object(),
      const FileSystemException('/privado'),
      PlatformException(code: 'interno'),
    ]) {
      expect(userMessage(error), 'No se pudo completar la operación.');
    }
  });

  test('traduce los códigos de sesión y conexión', () {
    expect(
      userMessage(AnyhowException('unauthenticated')),
      'Tu sesión ha expirado.',
    );
    expect(
      userMessage(AnyhowException('error_conexion')),
      'No se pudo conectar con GitHub.',
    );
  });

  test('conserva el código tipado de plantilla no disponible', () {
    final failure = VaultFailure.fromCore(
      'template_unavailable: Sin conexión.',
    );
    expect(failure.code, 'template_unavailable');
    expect(userMessage(failure), 'Sin conexión.');
    expect(
      VaultFailure.fromCore('Vault no disponible').code,
      'vault_unavailable',
    );
  });
}
