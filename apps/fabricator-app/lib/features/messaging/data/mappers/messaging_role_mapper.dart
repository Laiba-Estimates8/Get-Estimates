bool isMessagingFabricatorAllowed(Map<String, dynamic>? userData) {
  final role = (userData?['role'] ?? '').toString().trim().toLowerCase();
  return role == 'fabricator' ||
      role == 'admin' ||
      role == 'super_admin' ||
      role == 'support';
}
