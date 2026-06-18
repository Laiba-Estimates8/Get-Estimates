const _fabricatorAllowedRoles = <String>{
  'fabricator',
  'admin',
  'super_admin',
  'support',
};

bool isAllowedFabricatorRole(String? role) {
  final normalized = role?.trim().toLowerCase();
  if (normalized == null || normalized.isEmpty) {
    return true;
  }
  return _fabricatorAllowedRoles.contains(normalized);
}

bool isAllowedFabricatorUser(Map<String, dynamic>? userData) {
  final rawRole = userData?['role'];
  return isAllowedFabricatorRole(rawRole?.toString());
}
