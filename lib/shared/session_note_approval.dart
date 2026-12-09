typedef SessionDraft = ({
  String path,
  String id,
  bool reviewed,
  String pending,
});

abstract interface class SessionNoteApproval {
  Future<List<SessionDraft>> drafts(String project, List<String> paths);
  Future<int> approve(
    String project,
    List<String> ids, {
    required bool confirmReviewed,
  });
}
