import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show AnyhowException;

import '../domain/vault_failure.dart';

import '../../../src/rust/api/knowledge_vault.dart' as native;
import '../../../shared/session_note_approval.dart';
import '../application/agent_rules_gateway.dart';
import '../application/vault_gateway.dart';
import '../application/vault_removal_gateway.dart';
import '../application/vault_template_gateway.dart';
import '../application/vault_feed_gateway.dart';
import '../application/vault_rules_gateway.dart';
import '../application/vault_scan_gateway.dart';
import '../domain/vault_location.dart';
import '../domain/vault_structure.dart';

class CoreVaultGateway
    implements
        VaultGateway,
        VaultScanGateway,
        VaultRulesGateway,
        AgentRulesGateway,
        VaultFeedGateway,
        VaultTemplateGateway,
        SessionNoteApproval,
        VaultRemovalGateway {
  const CoreVaultGateway();

  Future<T> _call<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error, stackTrace) {
      _translate(error, stackTrace);
    }
  }

  Never _translate(Object error, StackTrace stackTrace) {
    final failure = switch (error) {
      AnyhowException(:final message) => VaultFailure.fromCore(message),
      TypeError() || FormatException() || RangeError() => const VaultFailure(
        'respuesta_invalida',
        'El Vault devolvió una respuesta no válida.',
      ),
      _ => error,
    };
    if (failure != error && error is! AnyhowException) {
      debugPrint('Vault: $error\n$stackTrace');
    }
    Error.throwWithStackTrace(failure, stackTrace);
  }

  @override
  Future<VaultRemoval?> removalPreview(String projectId) => _call(() async {
    final raw = await native.vaultRemovalPreview(projectId: projectId);
    if (raw == null) return null;
    final data = _map(raw);
    return (
      location: data['location'] as String,
      submodule: data['submodule'] as bool,
    );
  });

  @override
  Future<void> unlink(String projectId, VaultRemoval confirmed) => _call(
    () => native.unlinkVault(
      projectId: projectId,
      confirmed: jsonEncode({
        'location': confirmed.location,
        'submodule': confirmed.submodule,
      }),
    ),
  );

  @override
  Future<List<SessionDraft>> drafts(String project, List<String> paths) =>
      _call(
        () async => [
          for (final note
              in jsonDecode(
                    await native.sessionDraftNotes(
                      projectId: project,
                      paths: paths,
                    ),
                  )
                  as List)
            (
              path: note[0] as String,
              id: note[1] as String,
              reviewed: note[2] as bool,
              pending: note[3] as String,
            ),
        ],
      );

  @override
  Future<int> approve(
    String project,
    List<String> ids, {
    required bool confirmReviewed,
  }) async => (await approveNotes(
    project,
    ids,
    confirmReviewed: confirmReviewed,
  )).count;

  @override
  Future<void> createVault(
    String projectId,
    String path, {
    required bool useTemplate,
  }) => _call(
    () => native.applyTemplate(
      projectId: projectId,
      location: path,
      useTemplate: useTemplate,
    ),
  );

  @override
  Future<void> createVaultInRepository(
    String projectId,
    String repositoryUrl,
    String path, {
    required bool useTemplate,
  }) => _call(
    () => native.applyTemplateToNewRepository(
      projectId: projectId,
      repositoryUrl: repositoryUrl,
      location: path,
      useTemplate: useTemplate,
    ),
  );

  @override
  Future<FeedPreview> prepareFeed(String projectId) => _call(() async {
    final data = _map(await native.feedPreview(projectId: projectId));
    return (
      areas: [
        for (final area in data['areas'] as List)
          (path: area[0] as String, count: area[1] as int),
      ],
      warnings: List<String>.from(data['warnings'] as List),
      defaultRules: data['default_rules'] as bool,
      revision: data['revision'] as String,
    );
  });

  @override
  Future<RulesChat> startFeed(
    String projectId,
    String agent,
    String? model,
    String? effort, {
    required String expected,
    required bool confirmed,
  }) => _call(() async {
    final data = _map(
      await native.startFeed(
        projectId: projectId,
        agent: agent,
        model: model,
        effort: effort,
        expected: expected,
        confirmed: confirmed,
      ),
    );
    return (
      sessionId: data['session_id'] as String,
      prompt: data['prompt'] as String,
    );
  });

  @override
  Future<VaultNoteListing> listNotes(String projectId) => _call(() async {
    final listing = _map(await native.listNotes(projectId: projectId));
    final workflow = listing['workflow'] as Map<String, dynamic>;
    return (
      workflow: (
        field: workflow['field'] as String,
        pending: workflow['pending'] as String,
        approved: workflow['approved'] as String,
        source: workflow['source'] as String?,
      ),
      notes: [
        for (final note in listing['notes'] as List)
          (
            path: note['path'] as String,
            title:
                note['title'] as String? ??
                (note['path'] as String).split(RegExp(r'[/\\]')).last,
            status: switch (note['status']) {
              'draft' => VaultNoteStatus.draft,
              'approved' => VaultNoteStatus.approved,
              _ => null,
            },
            reviewed: note['revisado'] as bool,
            revision: note['revision'] as String,
          ),
      ],
    );
  });

  @override
  Future<VaultNoteResult> approveNotes(
    String projectId,
    List<String> paths, {
    required bool confirmReviewed,
  }) => _call(
    () async => _noteResult(
      await native.approveNotes(
        projectId: projectId,
        ids: paths,
        confirmReviewed: confirmReviewed,
      ),
    ),
  );

  @override
  Future<String> readNote(String projectId, String path) =>
      _call(() => native.readVaultNote(projectId: projectId, path: path));

  @override
  Future<VaultNoteResult> undoApproval(String projectId) => _call(
    () async =>
        _noteResult(await native.undoLastApproval(projectId: projectId)),
  );

  @override
  Future<bool> isSubmodule(String projectId) =>
      _call(() => native.vaultIsSubmodule(projectId: projectId));

  @override
  Future<void> commitVault(
    String projectId,
    String message, {
    required bool confirmPointer,
  }) => _call(
    () => native.commitVault(
      projectId: projectId,
      message: message,
      approved: true,
      confirmPointer: confirmPointer,
    ),
  );

  Map<String, dynamic> _map(String encoded) =>
      jsonDecode(encoded) as Map<String, dynamic>;

  VaultNoteResult _noteResult(String encoded) {
    final data = _map(encoded);
    return (
      count: data['count'] as int,
      skipped: List<String>.from(data['skipped'] as List),
    );
  }

  @override
  Future<RulesMerge> proposeRulesMerge(String projectId) => _call(() async {
    final snapshot = await native.proposeRulesMerge(projectId: projectId);
    final result = jsonDecode(snapshot) as Map<String, dynamic>;
    final existing = result['existing'] as List<dynamic>;
    return (
      snapshot: snapshot,
      agents: existing[0] as String?,
      claude: existing[1] as String?,
      defaults: result['defaults'] as String,
      proposed: result['proposed'] as String,
      primary: result['primary'] as String,
      secondary: result['secondary'] as String,
      diverged: result['diverged'] as bool,
    );
  });

  @override
  Future<RulesLinkOutcome> linkRuleFiles(
    String projectId,
    RulesMerge expected,
    String content, {
    required bool synchronized,
  }) => _call(
    () async => switch (await native.linkRuleFiles(
      projectId: projectId,
      expected: expected.snapshot,
      content: content,
      approved: true,
      synchronized: synchronized,
    )) {
      'linked' => RulesLinkOutcome.linked,
      'synchronized' => RulesLinkOutcome.synchronized,
      'symlink_unsupported' => RulesLinkOutcome.symlinkUnsupported,
      final outcome => throw FormatException(
        'Resultado de vinculación desconocido: $outcome',
      ),
    },
  );

  @override
  Future<RulesChat> startAgentRulesChat(
    String projectId,
    String agent,
    String? model,
    String proposal,
  ) => _call(() async {
    final result =
        jsonDecode(
              await native.startAgentRulesChat(
                projectId: projectId,
                agent: agent,
                model: model,
                proposal: proposal,
              ),
            )
            as Map<String, dynamic>;
    return (
      sessionId: result['session_id'] as String,
      prompt: result['prompt'] as String,
    );
  });

  @override
  Future<VaultRules?> readRules(String projectId) => _call(() async {
    final rules = await native.readRules(projectId: projectId);
    return rules == null ? null : _rules(rules);
  });

  @override
  Future<VaultRules> saveRules(
    String projectId,
    VaultRules expected,
    String content, {
    required bool confirmReviewed,
  }) => _call(
    () async => _rules(
      await native.saveRules(
        projectId: projectId,
        expected: jsonEncode({
          'content': expected.content,
          'path': expected.path,
          'is_default': expected.isDefault,
          'reviewed': expected.reviewed,
          'draft': expected.draft,
        }),
        content: content,
        approved: true,
        confirmReviewed: confirmReviewed,
      ),
    ),
  );

  @override
  Future<RulesChat> startRulesChat(
    String projectId,
    String agent,
    String? model,
    String proposal,
  ) => _call(() async {
    final result =
        jsonDecode(
              await native.startRulesChat(
                projectId: projectId,
                agent: agent,
                model: model,
                proposal: proposal,
              ),
            )
            as Map<String, dynamic>;
    return (
      sessionId: result['session_id'] as String,
      prompt: result['prompt'] as String,
    );
  });

  VaultRules _rules(String encoded) {
    final rules = jsonDecode(encoded) as Map<String, dynamic>;
    return (
      content: rules['content'] as String,
      path: rules['path'] as String,
      isDefault: rules['is_default'] as bool,
      reviewed: rules['reviewed'] as bool,
      draft: rules['draft'] as bool,
    );
  }

  @override
  Stream<VaultScanEvent> scan(String projectId, VaultLocation location) async* {
    try {
      await for (final event in native.scanStructure(
        projectId: projectId,
        location: location.path,
        repositoryUrl: location.repositoryUrl,
      )) {
        yield VaultScanEvent(
          kind: event.kind,
          id: event.scanId,
          read: event.read,
          total: event.total,
          structure: _structure(event.structure),
          error: event.error,
        );
      }
    } catch (error, stackTrace) {
      _translate(error, stackTrace);
    }
  }

  @override
  Future<VaultStructure?> cancelScan(String scanId) =>
      _call(() async => _structure(await native.cancelScan(scanId: scanId)));

  @override
  Future<VaultStructure?> getSavedStructure(String projectId) => _call(
    () async =>
        _structure(await native.getSavedStructure(projectId: projectId)),
  );

  @override
  Future<void> confirmStructure(
    String projectId,
    VaultLocation location,
    VaultStructure structure, {
    required bool draftRules,
  }) => _call(
    () => native.linkRecognizedVault(
      projectId: projectId,
      repositoryUrl: location.repositoryUrl,
      location: location.path,
      structure: jsonEncode(structure.values),
      draftRules: draftRules,
    ),
  );

  VaultStructure? _structure(String? encoded) => encoded == null
      ? null
      : VaultStructure(jsonDecode(encoded) as Map<String, dynamic>);

  @override
  Future<void> linkSameRepository(String projectId, String path) => _call(
    () => native.linkSameRepoVault(projectId: projectId, location: path),
  );

  @override
  Future<void> linkExistingRepository(
    String projectId,
    VaultLocation location,
  ) => _call(() async {
    final result = await native
        .linkExistingVaultWithEvents(
          projectId: projectId,
          repositoryUrl: location.repositoryUrl,
          location: location.path,
        )
        .first;
    if (result.kind != 'vault_linked') {
      throw VaultFailure(
        'link_failed',
        result.error ?? 'No se pudo vincular el Vault.',
      );
    }
  });
}
