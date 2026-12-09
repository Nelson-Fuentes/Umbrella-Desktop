import 'dart:convert';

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

  @override
  Future<VaultRemoval?> removalPreview(String projectId) async {
    final raw = await native.vaultRemovalPreview(projectId: projectId);
    if (raw == null) return null;
    final data = _map(raw);
    return (
      location: data['location'] as String,
      submodule: data['submodule'] as bool,
    );
  }

  @override
  Future<void> unlink(String projectId, VaultRemoval confirmed) =>
      native.unlinkVault(
        projectId: projectId,
        confirmed: jsonEncode({
          'location': confirmed.location,
          'submodule': confirmed.submodule,
        }),
      );

  @override
  Future<List<SessionDraft>> drafts(
    String project,
    List<String> paths,
  ) async => [
    for (final note
        in jsonDecode(
              await native.sessionDraftNotes(projectId: project, paths: paths),
            )
            as List)
      (
        path: note[0] as String,
        id: note[1] as String,
        reviewed: note[2] as bool,
        pending: note[3] as String,
      ),
  ];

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
  }) => native.applyTemplate(
    projectId: projectId,
    location: path,
    useTemplate: useTemplate,
  );

  @override
  Future<void> createVaultInRepository(
    String projectId,
    String repositoryUrl,
    String path, {
    required bool useTemplate,
  }) => native.applyTemplateToNewRepository(
    projectId: projectId,
    repositoryUrl: repositoryUrl,
    location: path,
    useTemplate: useTemplate,
  );

  @override
  Future<FeedPreview> prepareFeed(String projectId) async {
    final data = _map(await native.feedPreview(projectId: projectId));
    return (
      areas: [
        for (final area in data['areas'] as List)
          (path: area[0] as String, count: area[1] as int),
      ],
      warnings: (data['warnings'] as List).cast<String>(),
      defaultRules: data['default_rules'] as bool,
      revision: data['revision'] as String,
    );
  }

  @override
  Future<RulesChat> startFeed(
    String projectId,
    String agent,
    String? model,
    String? effort, {
    required String expected,
    required bool confirmed,
  }) async {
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
  }

  @override
  Future<VaultNoteListing> listNotes(String projectId) async {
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
  }

  @override
  Future<VaultNoteResult> approveNotes(
    String projectId,
    List<String> paths, {
    required bool confirmReviewed,
  }) async => _noteResult(
    await native.approveNotes(
      projectId: projectId,
      ids: paths,
      confirmReviewed: confirmReviewed,
    ),
  );

  @override
  Future<String> readNote(String projectId, String path) =>
      native.readVaultNote(projectId: projectId, path: path);

  @override
  Future<VaultNoteResult> undoApproval(String projectId) async =>
      _noteResult(await native.undoLastApproval(projectId: projectId));

  @override
  Future<bool> isSubmodule(String projectId) =>
      native.vaultIsSubmodule(projectId: projectId);

  @override
  Future<void> commitVault(
    String projectId,
    String message, {
    required bool confirmPointer,
  }) => native.commitVault(
    projectId: projectId,
    message: message,
    approved: true,
    confirmPointer: confirmPointer,
  );

  Map<String, dynamic> _map(String encoded) =>
      jsonDecode(encoded) as Map<String, dynamic>;

  VaultNoteResult _noteResult(String encoded) {
    final data = _map(encoded);
    return (
      count: data['count'] as int,
      skipped: (data['skipped'] as List).cast<String>(),
    );
  }

  @override
  Future<RulesMerge> proposeRulesMerge(String projectId) async {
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
  }

  @override
  Future<RulesLinkOutcome> linkRuleFiles(
    String projectId,
    RulesMerge expected,
    String content, {
    required bool synchronized,
  }) async => switch (await native.linkRuleFiles(
    projectId: projectId,
    expected: expected.snapshot,
    content: content,
    approved: true,
    synchronized: synchronized,
  )) {
    'linked' => RulesLinkOutcome.linked,
    'synchronized' => RulesLinkOutcome.synchronized,
    'symlink_unsupported' => RulesLinkOutcome.symlinkUnsupported,
    final outcome => throw StateError(
      'Resultado de vinculación desconocido: $outcome',
    ),
  };

  @override
  Future<RulesChat> startAgentRulesChat(
    String projectId,
    String agent,
    String? model,
    String proposal,
  ) async {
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
  }

  @override
  Future<VaultRules?> readRules(String projectId) async {
    final rules = await native.readRules(projectId: projectId);
    return rules == null ? null : _rules(rules);
  }

  @override
  Future<VaultRules> saveRules(
    String projectId,
    VaultRules expected,
    String content, {
    required bool confirmReviewed,
  }) async => _rules(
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
  );

  @override
  Future<RulesChat> startRulesChat(
    String projectId,
    String agent,
    String? model,
    String proposal,
  ) async {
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
  }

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
  Stream<VaultScanEvent> scan(String projectId, VaultLocation location) =>
      native
          .scanStructure(
            projectId: projectId,
            location: location.path,
            repositoryUrl: location.repositoryUrl,
          )
          .map(
            (event) => VaultScanEvent(
              kind: event.kind,
              id: event.scanId,
              read: event.read,
              total: event.total,
              structure: _structure(event.structure),
              error: event.error,
            ),
          );

  @override
  Future<VaultStructure?> cancelScan(String scanId) async =>
      _structure(await native.cancelScan(scanId: scanId));

  @override
  Future<VaultStructure?> getSavedStructure(String projectId) async =>
      _structure(await native.getSavedStructure(projectId: projectId));

  @override
  Future<void> confirmStructure(
    String projectId,
    VaultLocation location,
    VaultStructure structure, {
    required bool draftRules,
  }) => native.linkRecognizedVault(
    projectId: projectId,
    repositoryUrl: location.repositoryUrl,
    location: location.path,
    structure: jsonEncode(structure.values),
    draftRules: draftRules,
  );

  VaultStructure? _structure(String? encoded) => encoded == null
      ? null
      : VaultStructure(jsonDecode(encoded) as Map<String, dynamic>);

  @override
  Future<void> linkSameRepository(String projectId, String path) =>
      native.linkSameRepoVault(projectId: projectId, location: path);

  @override
  Future<void> linkExistingRepository(
    String projectId,
    VaultLocation location,
  ) async {
    final result = await native
        .linkExistingVaultWithEvents(
          projectId: projectId,
          repositoryUrl: location.repositoryUrl,
          location: location.path,
        )
        .first;
    if (result.kind != 'vault_linked') {
      throw VaultLinkException(result.error ?? 'No se pudo vincular el Vault.');
    }
  }
}

class VaultLinkException implements Exception {
  const VaultLinkException(this.message);

  final String message;

  @override
  String toString() => message;
}
