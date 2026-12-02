import '../../domain/repositories/auth_repository.dart';

class CancelLogin {
  const CancelLogin(this._repository);

  final AuthRepository _repository;

  Future<void> call(String attemptId) => _repository.cancelLogin(attemptId);
}
