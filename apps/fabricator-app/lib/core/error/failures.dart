abstract class Failure {
  const Failure(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

class PermissionFailure extends Failure {
  const PermissionFailure(super.message);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

class PersistenceFailure extends Failure {
  const PersistenceFailure(super.message);
}

class UnknownFailure extends Failure {
  const UnknownFailure(super.message);
}
