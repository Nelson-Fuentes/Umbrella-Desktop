import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('Detecta dependencias prohibidas y permite las compartidas', () {
    final domain = ['lib', 'modules', 'auth', 'domain', 'a.dart'];
    final application = ['lib', 'modules', 'auth', 'application', 'a.dart'];

    expect(
      dependencyViolation(domain, 'package:flutter/widgets.dart'),
      isNotNull,
    );
    expect(
      dependencyViolation(domain, '../../../src/rust/api.dart'),
      isNotNull,
    );
    expect(
      dependencyViolation(application, '../infrastructure/repository.dart'),
      isNotNull,
    );
    expect(
      dependencyViolation(
        domain,
        'package:umbrella_desktop/modules/workspace/a.dart',
      ),
      isNotNull,
    );
    expect(dependencyViolation(domain, '../../../shared/a.dart'), isNull);
    expect(dependencyViolation(application, '../domain/a.dart'), isNull);
    expect(
      dependencyViolation([
        'lib',
        'modules',
        'knowledge_vault',
        'application',
        'vault_controller.dart',
      ], '../infrastructure/core_vault_gateway.dart'),
      'dependencia hacia infrastructure',
    );
    expect(
      dependencyViolation([
        'lib',
        'modules',
        'agent_chat',
        'application',
        'chat_controller.dart',
      ], '../../terminal/infrastructure/terminal_panel.dart'),
      'dependencia entre módulos',
    );
  });

  test('Los módulos respetan los límites de capa y de módulo', () {
    final modules = Directory('lib/modules');
    final violations = <String>[];

    // Setup precede a la creación de los módulos funcionales.
    if (modules.existsSync()) {
      for (final file in modules.listSync(
        recursive: true,
        followLinks: false,
      )) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        final source = p.split(p.normalize(file.path));
        if (source.length < 4) continue;

        final unit = parseString(
          content: file.readAsStringSync(),
          path: file.path,
        ).unit;
        for (final directive in unit.directives) {
          final uris = <String?>[
            if (directive is UriBasedDirective) directive.uri.stringValue,
            if (directive is NamespaceDirective)
              for (final configuration in directive.configurations)
                configuration.uri.stringValue,
          ];
          for (final uri in uris.nonNulls) {
            final violation = dependencyViolation(source, uri);
            if (violation != null) {
              violations.add('${file.path} → $uri ($violation)');
            }
          }
        }
      }
    }

    expect(violations, isEmpty);
  });
}

String? dependencyViolation(List<String> source, String dependency) {
  final uri = Uri.parse(dependency);
  final inDomain = source.length >= 5 && source[3] == 'domain';
  final inApplication = source.length >= 5 && source[3] == 'application';

  if (inDomain &&
      uri.scheme == 'package' &&
      uri.pathSegments.firstOrNull == 'flutter') {
    return 'domain depende de Flutter';
  }

  final String destination;
  if (uri.scheme == 'package' &&
      uri.pathSegments.firstOrNull == 'umbrella_desktop') {
    destination = p.joinAll(['lib', ...uri.pathSegments.skip(1)]);
  } else if (!uri.hasScheme && !uri.hasAuthority) {
    destination = p.join(
      p.joinAll(source.take(source.length - 1)),
      uri.toFilePath(),
    );
  } else {
    return null;
  }
  final target = p.split(p.normalize(destination));

  if (inDomain &&
      target.length >= 4 &&
      target[0] == 'lib' &&
      target[1] == 'src' &&
      target[2] == 'rust') {
    return 'domain depende del puente Rust';
  }
  if (target.length >= 4 && target[0] == 'lib' && target[1] == 'modules') {
    if (source[2] != target[2]) {
      if (!inDomain &&
          !inApplication &&
          target.length == 4 &&
          target[3] == '${target[2]}.dart') {
        return null;
      }
      return 'dependencia entre módulos';
    }
    if (target.length >= 5 &&
        target[3] == 'infrastructure' &&
        (inApplication || inDomain)) {
      return 'dependencia hacia infrastructure';
    }
    if (inDomain && target.length >= 5 && target[3] == 'application') {
      return 'domain depende de application';
    }
  }
  return null;
}
