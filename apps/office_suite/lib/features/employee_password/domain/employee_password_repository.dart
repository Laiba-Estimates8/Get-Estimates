class PasswordChangeResult {
  const PasswordChangeResult({
    required this.sessionsRevoked,
    required this.auditRecorded,
  });
  final bool sessionsRevoked;
  final bool auditRecorded;
}

class PasswordChangeFailure implements Exception {
  const PasswordChangeFailure(this.message);
  final String message;
}

abstract class EmployeePasswordRepository {
  Future<PasswordChangeResult> changePassword({
    required String targetUid,
    required String administratorPassword,
    required String newPassword,
  });
}
