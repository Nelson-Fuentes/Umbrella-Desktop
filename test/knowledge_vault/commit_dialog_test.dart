import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_feed_gateway.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/commit_dialog.dart';

class _Gateway implements VaultFeedGateway {
  final choices = <bool>[];

  @override
  Future<void> commitVault(
    String projectId,
    String message, {
    required bool confirmPointer,
  }) async {
    choices.add(confirmPointer);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final (choice, expected) in [
    ('Escape', null),
    ('Fuera del diálogo', null),
    ('Solo el Vault', false),
    ('Actualizar puntero', true),
  ]) {
    testWidgets('Confirmación de guardado del Vault con $choice', (
      tester,
    ) async {
      final gateway = _Gateway();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<bool>(
                  context: context,
                  builder: (_) => CommitDialog(
                    projectId: 'project',
                    gateway: gateway,
                    isSubmodule: true,
                  ),
                ),
                child: const Text('Abrir guardado'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir guardado'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Commit y push'));
      await tester.pumpAndSettle();

      if (choice == 'Escape') {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      } else if (choice == 'Fuera del diálogo') {
        await tester.tapAt(const Offset(5, 5));
      } else {
        await tester.tap(find.text(choice));
      }
      await tester.pumpAndSettle();

      expect(gateway.choices, expected == null ? isEmpty : [expected]);
      expect(find.text('Actualizar el puntero del submódulo'), findsNothing);
      expect(
        find.text('Guardar en Git'),
        expected == null ? findsOneWidget : findsNothing,
      );
    });
  }
}
