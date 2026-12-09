@Tags(['golden'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:umbrella_desktop/app/theme/app_theme.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_controller.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_gateway.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_scan_controller.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/application/vault_scan_gateway.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/domain/vault_location.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/domain/vault_structure.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/vault_location_page.dart';
import 'package:umbrella_desktop/modules/knowledge_vault/infrastructure/views/vault_scan_page.dart';

import '../goldens/golden_setup.dart';

const location = VaultLocation(
  repositoryUrl: 'https://example.org/team/vault.git',
  path: 'Umbrella-Vault',
);

const detected = VaultStructure({
  'carpetas': {'Conceptos': 260, 'Fuentes': 380},
  'estados': {'approved': 280, 'draft': 182, 'sin_estado': 38},
  'reglas_encontradas': <String>[],
  'es_obsidian_valido': true,
  'convencion_enlaces': 'Wikilinks',
  'convencion_nombres': 'kebab-case',
  'muestreo': {'leidas': 500, 'total': 640},
});

void main() {
  setUpAll(loadBrandFonts);

  for (final dark in [false, true]) {
    final theme = dark ? 'oscuro' : 'claro';
    for (final finished in [false, true]) {
      final stage = finished ? 'scan' : 'scanning';
      testWidgets('$stage en tema $theme', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1440, 900);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final gateway = _ScanGateway();
        addTearDown(gateway.events.close);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: chatTheme(dark: dark),
            home: RepaintBoundary(
              key: goldenWindowKey,
              child: VaultScanPage(
                controller: VaultScanController(gateway, 'project', location),
              ),
            ),
          ),
        );
        gateway.events.add(const VaultScanEvent(kind: 'scan_started', id: '1'));
        gateway.events.add(
          finished
              ? const VaultScanEvent(kind: 'scan_finished', structure: detected)
              : const VaultScanEvent(
                  kind: 'scan_progress',
                  read: 180,
                  total: 640,
                  structure: detected,
                ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byKey(goldenWindowKey),
          matchesGoldenFile('goldens/vault_${stage}_$theme.png'),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });
    }
  }

  testWidgets('Agregar un repositorio exige confirmar el resumen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gateway = _ScanGateway();
    addTearDown(gateway.events.close);
    final controller = VaultController(gateway, 'project');
    addTearDown(controller.dispose);
    var closed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: chatTheme(dark: false),
        home: VaultLocationPage(
          controller: controller,
          scanGateway: gateway,
          onClose: () => closed = true,
        ),
      ),
    );
    await tester.tap(find.text('Usar un repositorio existente'));
    await tester.pump();
    await tester.enterText(
      find.byType(TextFormField).first,
      location.repositoryUrl,
    );
    await tester.tap(find.byTooltip('Reconocer estructura'));
    await tester.pump();
    gateway.events.add(
      const VaultScanEvent(kind: 'scan_finished', structure: detected),
    );
    await tester.pumpAndSettle();

    expect(find.text('Estructura detectada'), findsOneWidget);
    expect(gateway.confirmed, isNull);
    await tester.tap(find.text('Guardar como borrador de reglas'));
    await tester.tap(find.byTooltip('Confirmar y vincular'));
    await tester.pumpAndSettle();
    expect(gateway.confirmed, true);
    expect(closed, true);
  });

  testWidgets('Cancelar muestra el resultado parcial sin permitir vincular', (
    tester,
  ) async {
    final gateway = _ScanGateway();
    addTearDown(gateway.events.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: chatTheme(dark: false),
        home: VaultScanPage(
          controller: VaultScanController(gateway, 'project', location),
        ),
      ),
    );
    gateway.events.add(const VaultScanEvent(kind: 'scan_started', id: 'scan'));
    gateway.events.add(
      const VaultScanEvent(kind: 'scan_progress', read: 3, total: 640),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cancelar'));
    await tester.pumpAndSettle();
    expect(gateway.cancelledId, 'scan');
    expect(find.text('Reconocimiento cancelado'), findsOneWidget);
    expect(find.text('3 de 640 notas leídas'), findsOneWidget);
    expect(find.byTooltip('Confirmar y vincular'), findsNothing);
    expect(gateway.confirmed, isNull);
  });
}

class _ScanGateway implements VaultGateway, VaultScanGateway {
  final events = StreamController<VaultScanEvent>();
  bool? confirmed;
  String? cancelledId;

  @override
  Stream<VaultScanEvent> scan(String projectId, VaultLocation location) =>
      events.stream;

  @override
  Future<VaultStructure?> cancelScan(String id) async {
    cancelledId = id;
    final partial = VaultStructure({
      ...detected.values,
      'estados': {'approved': 0, 'draft': 3, 'sin_estado': 0},
      'muestreo': {'leidas': 3, 'total': 640},
    });
    events.add(VaultScanEvent(kind: 'scan_cancelled', structure: partial));
    return partial;
  }

  @override
  Future<void> confirmStructure(
    String projectId,
    VaultLocation location,
    VaultStructure structure, {
    required bool draftRules,
  }) async => confirmed = draftRules;

  @override
  Future<VaultStructure?> getSavedStructure(String projectId) async => null;

  @override
  Future<void> linkExistingRepository(
    String projectId,
    VaultLocation location,
  ) => throw StateError('El Vault requiere confirmación.');

  @override
  Future<void> linkSameRepository(String projectId, String path) =>
      throw StateError('El repositorio existente requiere reconocimiento.');
}
