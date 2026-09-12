/// Staff account administration is role-backed, never email-backed.
bool canManageOfficeUsers(Iterable<String> roles) => roles.any((role) {
  final key = role.toLowerCase().replaceAll(RegExp(r'[_\s-]'), '');
  return const {'cto', 'admin', 'superadmin'}.contains(key);
});

bool canManageOfficeUserDocument(Map<String, dynamic>? data) {
  if (data == null || data['isActive'] == false) return false;
  if (const {
    'disabled',
    'inactive',
    'suspended',
    'blocked',
    'deleted',
    'pending_deletion',
  }.contains('${data['accountStatus'] ?? ''}'.toLowerCase())) {
    return false;
  }
  return canManageOfficeUsers([
    if (data['role'] is String) data['role'] as String,
    if (data['roles'] is List) ...(data['roles'] as List).whereType<String>(),
  ]);
}
