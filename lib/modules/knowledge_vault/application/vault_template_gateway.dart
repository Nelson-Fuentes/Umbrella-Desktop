abstract interface class VaultTemplateGateway {
  Future<void> createVault(
    String projectId,
    String path, {
    required bool useTemplate,
  });
}
