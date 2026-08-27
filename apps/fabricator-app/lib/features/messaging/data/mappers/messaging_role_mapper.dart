import 'package:app/core/fabricator/fabricator_account_state.dart';

bool isMessagingFabricatorAllowed(Map<String, dynamic>? userData) {
  if (isFabricatorRoleAllowed(userData)) return true;
  final role = userData?['role']?.toString().trim().toLowerCase();
  final roles = userData?['roles'];
  return role == 'architect' ||
      (roles is Iterable &&
          roles.any(
            (value) => value.toString().trim().toLowerCase() == 'architect',
          ));
}
