typedef VaultRules = ({
  String content,
  String path,
  bool isDefault,
  bool reviewed,
  bool draft,
});

typedef RulesChat = ({String sessionId, String prompt});

typedef RulesAgent = ({
  String id,
  String name,
  List<String> models,
  bool freeModelEntry,
});

abstract interface class VaultRulesGateway {
  Future<VaultRules?> readRules(String projectId);

  Future<VaultRules> saveRules(
    String projectId,
    VaultRules expected,
    String content, {
    required bool confirmReviewed,
  });

  Future<RulesChat> startRulesChat(
    String projectId,
    String agent,
    String? model,
    String proposal,
  );
}
