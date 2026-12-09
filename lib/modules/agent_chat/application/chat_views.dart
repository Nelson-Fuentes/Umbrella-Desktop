typedef ChatMap = Map<String, Object?>;

String agentName(String agent) => switch (agent) {
  'codex' => 'Codex',
  'claude_code' => 'Claude Code',
  'antigravity' => 'Antigravity',
  _ => agent,
};

class AgentChoice {
  const AgentChoice(this.agent, [this.model, this.effort]);
  final String agent;
  final String? model;
  final String? effort;
  String get label =>
      '${agentName(agent)} · ${model ?? 'Predeterminado'}${effort == null ? '' : ' · ${effortName(effort!)}'}';
}

String effortName(String level) => switch (level) {
  'low' => 'Bajo',
  'medium' => 'Medio',
  'high' => 'Alto',
  'minimal' => 'Mínimo',
  'xhigh' => 'Muy alto',
  'max' => 'Máximo',
  _ => level,
};

class ChatAgent {
  const ChatAgent(this.data);
  final ChatMap data;
  String get id => data['agent']! as String;
  String get name => agentName(id);
  String get status => data['status']! as String;
  String? get version => data['version'] as String?;
  bool get enabled => data['enabled'] == true;
  bool get available => status == 'available';
  bool get freeModelEntry => data['free_model_entry'] == true;
  List<String> get models => (data['models'] as List).cast<String>();
  List<String> efforts(String? model) {
    final values = data['efforts'] as Map?;
    return (values?[model] as List?)?.cast<String>() ?? const [];
  }
}

class ChatSessionSummary {
  const ChatSessionSummary(this.data);
  final ChatMap data;
  String get id => data['id']! as String;
  String get title => (data['title'] as String?)?.trim().isNotEmpty == true
      ? data['title']! as String
      : 'Sesión nueva';
  String? get summary => data['summary'] as String?;
  bool get running => data['running'] == true;
  int get updatedAt => data['updated_at'] as int? ?? 0;
  AgentChoice get choice => AgentChoice(
    data['agent']! as String,
    data['model'] == 'predeterminado' ? null : data['model'] as String?,
    data['effort'] as String?,
  );
}

class ChatAction {
  const ChatAction(this.data);
  final ChatMap data;
  String get id => data['id']! as String;
  String get messageId => data['message_id']! as String;
  String get kind => data['kind']! as String;
  String get outcome => data['outcome']! as String;
  String get description => data['description']! as String;
  String? get diff => data['diff'] as String?;
}

class ChatUsage {
  const ChatUsage(this.data);
  final ChatMap data;
  String get agent => data['agent']! as String;
  String get label => data['limit_label']! as String;
  String? get model => data['model'] as String?;
  String get window => data['window']! as String;
  double? get percent => (data['used_percent'] as num?)?.toDouble();
  int? get resetAt => data['resets_at'] as int?;
  int get observedAt => data['observed_at']! as int;
  String get key => '$agent/$label/$model/$window';
}

class ChatContext {
  const ChatContext(this.data);
  final ChatMap data;
  double? get percent {
    final used = data['used_tokens'] as num?;
    final window = data['window_tokens'] as num?;
    return used == null || window == null || window <= 0
        ? null
        : used * 100 / window;
  }
}
