import 'package:app/core/fabricator/fabricator_account_state.dart';

bool isMessagingFabricatorAllowed(Map<String, dynamic>? userData) {
  return isFabricatorRoleAllowed(userData);
}
