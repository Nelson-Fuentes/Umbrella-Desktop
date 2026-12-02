enum LoginFailure implements Exception {
  denied,
  expired,
  providerUnavailable,
  secureStorageUnavailable,
  missingGithubClientId,
}
