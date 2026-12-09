class VaultStructure {
  const VaultStructure(this.values);

  final Map<String, dynamic> values;

  Map<String, int> get folders =>
      (values['carpetas'] as Map).cast<String, int>();
  Map<String, int> get statuses =>
      (values['estados'] as Map).cast<String, int>();
  List<String> get rules =>
      (values['reglas_encontradas'] as List).cast<String>();
  bool get isObsidian => values['es_obsidian_valido'] as bool;
  String? get links => values['convencion_enlaces'] as String?;
  String? get names => values['convencion_nombres'] as String?;
  int get read => values['muestreo']['leidas'] as int;
  int get total => values['muestreo']['total'] as int;
}

class VaultScanEvent {
  const VaultScanEvent({
    required this.kind,
    this.id,
    this.read = 0,
    this.total,
    this.structure,
    this.error,
  });

  final String kind;
  final String? id;
  final int read;
  final int? total;
  final VaultStructure? structure;
  final String? error;
}
