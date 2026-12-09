import 'vault_rules_gateway.dart';

typedef RulesMerge = ({
  String snapshot,
  String? agents,
  String? claude,
  String defaults,
  String proposed,
  String primary,
  String secondary,
  bool diverged,
});

enum RulesLinkOutcome { linked, symlinkUnsupported, synchronized }

abstract interface class AgentRulesGateway {
  Future<RulesMerge> proposeRulesMerge(String projectId);

  Future<RulesLinkOutcome> linkRuleFiles(
    String projectId,
    RulesMerge expected,
    String content, {
    required bool synchronized,
  });

  Future<RulesChat> startAgentRulesChat(
    String projectId,
    String agent,
    String? model,
    String proposal,
  );
}
