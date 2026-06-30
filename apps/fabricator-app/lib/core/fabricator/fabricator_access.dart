import 'package:app/core/fabricator/fabricator_account_state.dart';

bool isAllowedFabricatorUser(Map<String, dynamic>? userData) {
  return isFabricatorRoleAllowed(userData);
}
