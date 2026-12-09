import 'vault_rules_gateway.dart';

enum VaultNoteStatus { draft, approved }

typedef VaultNote = ({
  String path,
  String title,
  VaultNoteStatus? status,
  bool reviewed,
  String revision,
});
typedef VaultNoteWorkflow = ({
  String field,
  String pending,
  String approved,
  String? source,
});
typedef VaultNoteListing = ({
  VaultNoteWorkflow workflow,
  List<VaultNote> notes,
});
typedef VaultNoteResult = ({int count, List<String> skipped});
typedef FeedArea = ({String path, int count});
typedef FeedSession = ({String id, String title});
typedef FeedAgent = ({
  String id,
  String name,
  List<String> models,
  bool freeModelEntry,
  Map<String, String> Function(String model) efforts,
});
typedef FeedPreview = ({
  List<FeedArea> areas,
  List<String> warnings,
  bool defaultRules,
  String revision,
});

abstract interface class VaultFeedGateway {
  Future<FeedPreview> prepareFeed(String projectId);
  Future<RulesChat> startFeed(
    String projectId,
    String agent,
    String? model,
    String? effort, {
    required String expected,
    required bool confirmed,
  });
  Future<VaultNoteListing> listNotes(String projectId);
  Future<String> readNote(String projectId, String path);
  Future<VaultNoteResult> approveNotes(
    String projectId,
    List<String> paths, {
    required bool confirmReviewed,
  });
  Future<VaultNoteResult> undoApproval(String projectId);
  Future<bool> isSubmodule(String projectId);
  Future<void> commitVault(
    String projectId,
    String message, {
    required bool confirmPointer,
  });
}
