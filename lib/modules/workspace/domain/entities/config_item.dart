enum ConfigItemKind {
  estado,
  etiqueta,
  campoEstimate,
  campoImpactScore,
  iteracion,
  prioridad,
}

class ConfigItem {
  const ConfigItem(this.kind, this.key, this.present);

  final ConfigItemKind kind;
  final String key;
  final bool present;
}
