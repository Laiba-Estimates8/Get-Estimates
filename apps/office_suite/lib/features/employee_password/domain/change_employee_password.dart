import 'employee_password_repository.dart';

String? validateEmployeePassword(String value) {
  if (value.length < 8 ||
      value.length > 128 ||
      !RegExp(r'[a-z]').hasMatch(value) ||
      !RegExp(r'[A-Z]').hasMatch(value) ||
      !RegExp(r'[0-9]').hasMatch(value) ||
      !RegExp(r'[^a-zA-Z0-9\s]').hasMatch(value)) {
    return 'Use 8–128 characters with uppercase, lowercase, a number, and a special character.';
  }
  return null;
}

bool canManageEmployeePasswords(String role) {
  final normalized = role.toLowerCase().replaceAll(RegExp(r'[_\s-]'), '');
  return normalized == 'superadmin' ||
      normalized == 'cto' ||
      normalized == 'hr';
}

class ChangeEmployeePassword {
  const ChangeEmployeePassword(this._repository);
  final EmployeePasswordRepository _repository;

  Future<PasswordChangeResult> call({
    required String targetUid,
    required String administratorPassword,
    required String newPassword,
    required String confirmation,
  }) {
    final error = validateEmployeePassword(newPassword);
    if (error != null) throw PasswordChangeFailure(error);
    if (newPassword != confirmation) {
      throw const PasswordChangeFailure('The new passwords do not match.');
    }
    if (administratorPassword.isEmpty || targetUid.isEmpty) {
      throw const PasswordChangeFailure(
        'Enter your current administrator password.',
      );
    }
    return _repository.changePassword(
      targetUid: targetUid,
      administratorPassword: administratorPassword,
      newPassword: newPassword,
    );
  }
}
