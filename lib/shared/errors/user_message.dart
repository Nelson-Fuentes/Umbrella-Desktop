import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show AnyhowException;

import 'user_facing_failure.dart';

String userMessage(Object error) {
  const fallback = 'No se pudo completar la operación.';
  final String? rawMessage = switch (error) {
    AnyhowException(:final message) ||
    UserFacingFailure(:final message) => message,
    Exception() => _exceptionMessage(error),
    StateError() => error.message.toString(),
    _ => null,
  };
  if (rawMessage == null) {
    debugPrint('Error inesperado: $error');
    return fallback;
  }

  var message = rawMessage.trimLeft();
  if (message.startsWith('AnyhowException(')) {
    message = message.substring('AnyhowException('.length).trimRight();
    if (message.endsWith(')')) {
      message = message.substring(0, message.length - 1);
    }
  }
  message = message
      .replaceFirst(RegExp(r'^(?:(?:Exception:|Bad state:)[ \t]*)+'), '')
      .split(RegExp(r'\r?\n'))
      .first
      .trim();
  return switch (message) {
    'unauthenticated' => 'Tu sesión ha expirado.',
    'error_conexion' => 'No se pudo conectar con GitHub.',
    '' => fallback,
    _ => message,
  };
}

String? _exceptionMessage(Exception error) {
  final description = error.toString();
  return description.startsWith('Exception: ') ? description : null;
}
