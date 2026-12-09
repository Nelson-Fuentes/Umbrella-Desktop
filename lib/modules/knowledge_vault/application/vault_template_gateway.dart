abstract interface class VaultTemplateGateway {
  Future<void> createVault(
    String projectId,
    String path, {
    required bool useTemplate,
  });

  /// Agrega un repositorio recién creado como submódulo y lo inicializa.
  Future<void> createVaultInRepository(
    String projectId,
    String repositoryUrl,
    String path, {
    required bool useTemplate,
  });
}
