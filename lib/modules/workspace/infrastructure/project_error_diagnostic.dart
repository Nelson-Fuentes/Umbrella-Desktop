import 'package:flutter/foundation.dart';

class ProjectErrorDiagnostic implements Exception {
  const ProjectErrorDiagnostic(this.detail);

  final String detail;
}

void logProjectError(Object error, StackTrace stackTrace) {
  debugPrint('Workspace: $error\n$stackTrace');
}

String projectErrorDetail(Object error, StackTrace stackTrace) {
  if (error is ProjectErrorDiagnostic) return error.detail;

  logProjectError(error, stackTrace);
  return truncateProjectErrorDetail(error.runtimeType.toString());
}

String truncateProjectErrorDetail(String detail) {
  const maxLength = 48;
  return detail.length <= maxLength
      ? detail
      : '${detail.substring(0, maxLength - 1)}…';
}
